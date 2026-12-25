import AppKit
import SwiftUI
import SpriteKit
import ServiceManagement
import ColorSync

final class DesktopWindow: NSWindow {
    var interactive = false
    override var canBecomeKey: Bool { interactive }
    override var canBecomeMain: Bool { false }
}
final class InteractiveDeskView: SKView {
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
struct DisplayChoice: Identifiable {
    let id: String
    let name: String
}
/// A tiny, nonactivating and click-through window owned solely by Winter Desk.
@MainActor
final class FloatingReindeer: NSObject {
    private let window:DesktopWindow
    private let view:SKView
    private let actor:SKNode
    private let bounds:NSRect
    private var timer:Timer?
    private var last=Date()
    private var direction:CGFloat=1
    private let actorScale:CGFloat
    let animated:Bool
    init(bounds:NSRect,animated:Bool) {
        self.bounds=bounds;self.animated=animated
        let size=NSSize(width:min(146,bounds.width),height:min(118,max(1,bounds.height-8)))
        let rect=NSRect(x:animated ? bounds.minX : bounds.maxX-size.width,y:bounds.minY+8,width:size.width,height:size.height)
        window=DesktopWindow(contentRect:rect,styleMask:.borderless,backing:.buffered,defer:false)
        window.level = .floating;window.isOpaque=false;window.backgroundColor = .clear
        window.hasShadow=false;window.ignoresMouseEvents=true;window.isReleasedWhenClosed=false
        window.collectionBehavior=[.canJoinAllSpaces,.stationary,.ignoresCycle]
        window.hidesOnDeactivate=false
        view=SKView(frame:NSRect(origin:.zero,size:size));view.allowsTransparency=true;view.preferredFramesPerSecond=24
        let scene=SKScene(size:size);scene.backgroundColor = .clear
        actorScale=max(0.01,min(0.85,size.width/155,(size.height-5)/125))
        actor=WinterArt.reindeer(animated:animated);actor.setScale(actorScale)
        if !animated && !ReindeerLayout.facesRight(position:Double(rect.midX),center:Double(bounds.midX)) {actor.xScale = -actorScale}
        actor.position=CGPoint(x:size.width/2,y:5);scene.addChild(actor)
        super.init()
        window.contentView=view;view.presentScene(scene);window.setFrame(rect,display:false);window.orderFrontRegardless()
        if animated && bounds.width>size.width {
            let t=Timer(timeInterval:1.0/24,target:self,selector:#selector(step(_:)),userInfo:nil,repeats:true)
            RunLoop.main.add(t,forMode:.common);timer=t
        }
    }
    @objc private func step(_ timer:Timer) {
        let now=Date(),dt=min(0.1,now.timeIntervalSince(last));last=now
        let frame=window.frame,lo=bounds.minX,hi=max(lo,bounds.maxX-frame.width)
        var x=frame.minX+direction*CGFloat(dt)*42
        if x>=hi {x=hi;direction = -1;actor.xScale = -actorScale}
        if x<=lo {x=lo;direction = 1;actor.xScale = actorScale}
        window.setFrameOrigin(NSPoint(x:x,y:frame.minY))
    }
    func shutdown() {
        timer?.invalidate();timer=nil;window.orderOut(nil);view.presentScene(nil);window.close()
    }
}
@MainActor
final class DesktopLayer {
    let backdrop: DesktopWindow
    let overlay: DesktopWindow
    let view: SKView
    let scene: WinterScene
    let visibleBounds:NSRect
    private let fullBounds:NSRect
    private let backingScale:CGFloat
    private var floatingDeer:FloatingReindeer?
    init(screen: NSScreen) {
        let bounds=screen.visibleFrame;visibleBounds=bounds;fullBounds=screen.frame;backingScale=screen.backingScaleFactor
        backdrop=DesktopWindow(contentRect:screen.frame,styleMask:.borderless,backing:.buffered,defer:false)
        backdrop.level=NSWindow.Level(rawValue:Int(CGWindowLevelForKey(.desktopWindow))+1)
        backdrop.contentView=WinterBackdrop(frame:NSRect(origin:.zero,size:screen.frame.size))
        backdrop.backgroundColor = .black
        backdrop.hasShadow=false;backdrop.ignoresMouseEvents=true
        overlay=DesktopWindow(contentRect:bounds,styleMask:.borderless,backing:.buffered,defer:false)
        overlay.level=NSWindow.Level(rawValue:Int(CGWindowLevelForKey(.desktopIconWindow))+1)
        overlay.isOpaque=false;overlay.backgroundColor = .clear
        overlay.hasShadow=false;overlay.ignoresMouseEvents=true
        for window in [backdrop,overlay] {
            window.isReleasedWhenClosed=false
            window.isMovable=false
            window.collectionBehavior=[.canJoinAllSpaces,.stationary,.ignoresCycle]
            window.hidesOnDeactivate=false
        }
        backdrop.setFrame(screen.frame,display:false)
        overlay.setFrame(bounds,display:false)
        view=InteractiveDeskView(frame:NSRect(origin:.zero,size:bounds.size))
        view.allowsTransparency=true
        view.preferredFramesPerSecond=30
        view.ignoresSiblingOrder=false
        scene=WinterScene(size:bounds.size);scene.scaleMode = .resizeFill
        overlay.contentView=view
        view.presentScene(scene)
    }
    func matches(_ screen:NSScreen)->Bool {
        fullBounds==screen.frame && visibleBounds==screen.visibleFrame && backingScale==screen.backingScaleFactor
    }
    func updateFloatingDeer(_ settings:WinterSettings) {
        let enabled=settings.decorationsVisible && settings.wanderingReindeer == true && settings.reindeerAboveWindows == true
        let animated = !settings.reducedMotion
        if !enabled || floatingDeer?.animated != animated {floatingDeer?.shutdown();floatingDeer=nil}
        if enabled && floatingDeer == nil {floatingDeer=FloatingReindeer(bounds:visibleBounds,animated:animated)}
    }
    func shutdown() {
        floatingDeer?.shutdown();floatingDeer=nil
        overlay.ignoresMouseEvents=true;overlay.orderOut(nil);overlay.close()
        backdrop.orderOut(nil);backdrop.close();view.presentScene(nil)
    }
}

@MainActor
final class DeskController: NSObject, NSApplicationDelegate, NSWindowDelegate, ObservableObject {
    @Published private(set) var settings=WinterSettings.load(from:UserDefaults.standard.data(forKey:"winterDesk.settings.v1"))
    @Published private(set) var mode:DeskMode = .atmosphere
    @Published private(set) var interactionActive = false
    @Published private(set) var tool:DeskTool = .ornament
    @Published private(set) var color:OrnamentColor = .ruby
    @Published private(set) var multicolorLights = false
    @Published private(set) var panelContentHeight:CGFloat=560
    @Published private(set) var panelContentWidth:CGFloat=400
    private var decorateTool:DeskTool = .ornament
    private var playTool:DeskTool = .snowball
    @Published private(set) var displays:[DisplayChoice]=[]
    @Published private(set) var activeDisplayID=""
    @Published var openAtLogin=false
    @Published var notice:String?
    private var layers:[String:DesktopLayer]=[:]
    private var interactionGeneration=0
    @Published private var undoCompositions:[String:DeskComposition]=[:]
    private var statusItem:NSStatusItem!
    private var panel:NSPanel?
    private var panelLaunchScreen:NSScreen?
    private var localMonitor:Any?
    private var observer:NSObjectProtocol?
    private var greetingTimer:Timer?
    private var greetingHideTimer:Timer?
    private var greetingWindow:DesktopWindow?


    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        statusItem=NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
        statusItem.autosaveName="WinterDesk.control"
        statusItem.isVisible=true
        statusItem.button?.image=NSImage(systemSymbolName:"snowflake",accessibilityDescription:"Winter Desk")
        statusItem.button?.image?.isTemplate=true
        statusItem.button?.target=self;statusItem.button?.action=#selector(togglePanel)
        statusItem.button?.toolTip="Winter Desk"
        observer=NotificationCenter.default.addObserver(forName:NSApplication.didChangeScreenParametersNotification,object:nil,queue:.main) { [weak self] _ in
            Task { @MainActor in self?.rebuildDisplays() }
        }
        localMonitor=NSEvent.addLocalMonitorForEvents(matching:.keyDown) { [weak self] event in
            if event.keyCode==53,let self,self.interactionActive {self.finishInteraction();return nil}
            return event
        }
        let defaults=UserDefaults.standard
        if defaults.data(forKey:"winterDesk.preBranchGeometryBackup")==nil,let previous=defaults.data(forKey:"winterDesk.settings.v1") {defaults.set(previous,forKey:"winterDesk.preBranchGeometryBackup")}
        if defaults.data(forKey:"winterDesk.preDisplayUUIDBackup")==nil,let previous=defaults.data(forKey:"winterDesk.settings.v1") {defaults.set(previous,forKey:"winterDesk.preDisplayUUIDBackup")}
        rebuildDisplays()
        if !UserDefaults.standard.bool(forKey:"winterDesk.hasLaunched") {
            UserDefaults.standard.set(true,forKey:"winterDesk.hasLaunched");showPanelFromPointer()
        }
    }
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool)->Bool {
        statusItem.isVisible=true;showPanelFromPointer();return true
    }
    func applicationDidResignActive(_ notification:Notification) {
        // A different app gaining focus must never leave the desktop input captured.
        if interactionActive {stopInteraction()}
    }
    func applicationWillTerminate(_ notification:Notification) {
        if let localMonitor {NSEvent.removeMonitor(localMonitor)}
        if let observer {NotificationCenter.default.removeObserver(observer)}
        stopGreetings()
        save()
        layers.values.forEach {$0.shutdown()}
    }
    private func displayCandidate(_ screen:NSScreen,index:Int)->DisplayIdentityCandidate {
        let number=screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
        let uuid=number.flatMap { CGDisplayCreateUUIDFromDisplayID($0.uint32Value)?.takeRetainedValue() }
        let stable=uuid.map { CFUUIDCreateString(nil,$0) as String }
        return DisplayIdentityCandidate(uuid:stable,legacyID:number?.stringValue,
            fallback:"\(screen.localizedName):\(index):\(screen.frame)")
    }
    private func rebuildDisplays() {
        // End interaction before changing any window geometry, and dismiss stale floating windows.
        stopInteraction()
        stopGreetings()
        let drawable=NSScreen.screens.filter { $0.frame.width>0 && $0.frame.height>0 && $0.visibleFrame.width>0 && $0.visibleFrame.height>0 }
        let numbers=Set(drawable.compactMap { ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value })
        let screens=drawable.filter { screen in
            guard let number=(screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value else {return true}
            let mirrorSource=CGDisplayMirrorsDisplay(number)
            // AppKit sometimes exposes only the drawable member. Never remove the sole drawable.
            return mirrorSource == kCGNullDirectDisplay || !numbers.contains(mirrorSource)
        }
        let candidates=screens.enumerated().map { displayCandidate($0.element,index:$0.offset) }
        let keys=DisplayRouting.keys(candidates)
        // Migrate all attached screens even if only one is currently enabled.
        for (i,key) in keys.enumerated() {
            settings.prepareDisplay(key:key,legacyID:candidates[i].legacyID)
        }
        let enabled=DisplayRouting.enabledKeys(keys,scope:settings.effectiveDisplayScope)
        let keep=Set(enabled)
        // Preserve unchanged layers rather than restarting all animation on another screen's change.
        for key in Array(layers.keys) {
            guard keep.contains(key),let i=keys.firstIndex(of:key),layers[key]?.matches(screens[i]) == true else {
                layers.removeValue(forKey:key)?.shutdown()
                continue
            }
        }
        for key in enabled {
            guard layers[key] == nil,let i=keys.firstIndex(of:key) else {continue}
            let layer=DesktopLayer(screen:screens[i])
            layer.scene.onChange={ [weak self] composition in
                guard let self, self.layers[key] != nil else {return}
                self.settings.displays[key]=composition
                self.save()
            }
            layer.scene.onEscape={ [weak self] in self?.finishInteraction() }
            layers[key]=layer
        }
        let names=Dictionary(grouping:screens.map{$0.localizedName},by:{$0})
        displays=enabled.compactMap { key in
            guard let i=keys.firstIndex(of:key) else {return nil}
            let name=screens[i].localizedName + ((names[screens[i].localizedName]?.count ?? 0)>1 ? " \(i+1)" : "") + (i==0 ? " (Main)" : "")
            return DisplayChoice(id:key,name:name)
        }
        activeDisplayID=DisplayRouting.selectedKey(enabled,preferred:settings.preferredDisplayID) ?? ""
        if let panel,let primary=screens.first {
            let screen=panel.screen.flatMap { current in screens.first(where:{$0 == current}) } ?? primary
            fitPanel(panel,to:screen.visibleFrame)
        }
        save();applyAll()
    }
    func setDisplayScope(_ scope:DisplayScope) {
        guard scope != settings.effectiveDisplayScope else {return}
        settings.displayScope=scope
        rebuildDisplays()
    }
    private func save() {
        if let data=try? JSONEncoder().encode(settings) {UserDefaults.standard.set(data,forKey:"winterDesk.settings.v1")}
    }
    private func applyAll() {
        for (key,layer) in layers {
            let presentation=DesktopPresentation(interactionActive:interactionActive,mode:mode,decorationsVisible:settings.decorationsVisible,winterBackdrop:settings.winterBackdrop,activeDisplay:key == activeDisplayID)
            let editing=presentation.editing
            layer.scene.configure(settings.displays[key] ?? .festive(),settings:settings,mode:editing ? mode : .atmosphere,tool:tool,color:color,multicolorLights:multicolorLights)
            layer.updateFloatingDeer(settings)
            // Only the explicit interaction rises to ordinary application level (not floating).
            // Restore the backdrop's desktop level before making it opaque again.
            // On other displays and when the backdrop is toggled off, never raise it.
            if !presentation.backdropRaised {
                layer.backdrop.level=NSWindow.Level(rawValue:Int(CGWindowLevelForKey(.desktopWindow))+1)
                layer.backdrop.alphaValue=presentation.backdropOpacity
            }
            // Passive desktop windows are returned below ordinary apps immediately.
            layer.overlay.level=editing ? .normal : NSWindow.Level(rawValue:Int(CGWindowLevelForKey(.desktopIconWindow))+1)
            layer.overlay.interactive=editing
            layer.overlay.ignoresMouseEvents = !editing
            if settings.decorationsVisible {
                layer.view.isPaused=false;layer.overlay.orderFrontRegardless()
            } else {layer.view.isPaused=true;layer.overlay.orderOut(nil)}
            if presentation.backdropVisible {
                if presentation.backdropRaised {
                    // Both windows use the ordinary level. Explicit ordering keeps the
                    // click-through backdrop just beneath the interactive decorations.
                    layer.backdrop.alphaValue=presentation.backdropOpacity
                    layer.backdrop.level = .normal
                    layer.backdrop.order(.below,relativeTo:layer.overlay.windowNumber)
                } else {layer.backdrop.orderFrontRegardless()}
            } else {layer.backdrop.orderOut(nil)}
        }
        updateGreetingSchedule()
    }
    private func stopGreetings() {
        greetingTimer?.invalidate();greetingTimer=nil
        greetingHideTimer?.invalidate();greetingHideTimer=nil
        greetingWindow?.orderOut(nil);greetingWindow?.close();greetingWindow=nil
    }
    private func updateGreetingSchedule() {
        guard settings.decorationsVisible && settings.festiveGreeting == true && !layers.isEmpty else {stopGreetings();return}
        guard greetingTimer==nil && greetingWindow==nil else {return}
        let timer=Timer(timeInterval:Double.random(in:240...540),target:self,
                        selector:#selector(scheduledGreeting(_:)),userInfo:nil,repeats:false)
        RunLoop.main.add(timer,forMode:.common);greetingTimer=timer
    }
    func previewGreeting() {
        guard settings.decorationsVisible else {return}
        stopGreetings();showGreeting()
    }
    @objc private func scheduledGreeting(_ timer:Timer) {showGreeting()}
    private func showGreeting() {
        greetingTimer?.invalidate();greetingTimer=nil
        guard settings.decorationsVisible, let layer=layers[activeDisplayID] else {return}
        greetingWindow?.orderOut(nil);greetingWindow?.close()
        let b=layer.visibleBounds,w=min(900,b.width-24),h=min(CGFloat(190),b.height-8)
        guard w>80,h>50 else {updateGreetingSchedule();return}
        let y=b.midY-h/2
        let rect=NSRect(x:b.midX-w/2,y:y,width:w,height:h)
        let window=DesktopWindow(contentRect:rect,styleMask:.borderless,backing:.buffered,defer:false)
        window.level = .floating;window.isOpaque=false;window.backgroundColor = .clear
        window.hasShadow=false;window.ignoresMouseEvents=true;window.isReleasedWhenClosed=false
        window.collectionBehavior=[.canJoinAllSpaces,.stationary,.ignoresCycle]
        window.hidesOnDeactivate=false
        window.contentView=GreetingView(frame:NSRect(origin:.zero,size:rect.size))
        greetingWindow=window;window.setFrame(rect,display:false);window.orderFrontRegardless()
        let timer=Timer(timeInterval:3.5,target:self,selector:#selector(hideGreeting(_:)),userInfo:nil,repeats:false)
        RunLoop.main.add(timer,forMode:.common);greetingHideTimer=timer
    }
    @objc private func hideGreeting(_ timer:Timer) {
        greetingHideTimer?.invalidate();greetingHideTimer=nil
        greetingWindow?.orderOut(nil);greetingWindow?.close();greetingWindow=nil
        updateGreetingSchedule()
    }
    func setMode(_ next:DeskMode) {
        guard next != mode, settings.decorationsVisible || next == .atmosphere else {return}
        interactionGeneration += 1
        interactionActive=false
        mode=next
        updateStatusIcon()
        if next == .decorate {tool=decorateTool}
        if next == .play {tool=playTool}
        layers.values.forEach {$0.scene.cancelPending()};applyAll()
    }
    private func updateStatusIcon() {
        statusItem?.button?.image=NSImage(systemSymbolName:interactionActive ? "paintbrush.pointed.fill" : "snowflake",
                                         accessibilityDescription:interactionActive ? "Winter Desk: interaction active" : "Winter Desk")
        statusItem?.button?.image?.isTemplate=true
    }
    func beginInteraction() {
        guard mode != .atmosphere, settings.decorationsVisible,
              let layer=layers[activeDisplayID] else {return}
        guard tool != .gift || settings.presentsVisible else {return};notice=nil
        NSApp.activate(ignoringOtherApps:true)
        interactionGeneration += 1
        let generation=interactionGeneration
        interactionActive=true
        updateStatusIcon();applyAll()
        layer.overlay.makeKeyAndOrderFront(nil)
        if layer.overlay.makeFirstResponder(layer.view) {
            panel?.orderOut(nil)
        } else {
            notice="Could not focus the desktop. Please try again."
            showPanel()
        }
        // Never keep desktop input captured if macOS refuses to focus our desktop window.
        DispatchQueue.main.asyncAfter(deadline:.now()+0.35) { [weak self, weak layer] in
            guard let self, self.interactionActive, self.interactionGeneration==generation else {return}
            guard layer?.overlay.isKeyWindow == true, NSApp.isActive else {
                self.notice="Desktop focus was unavailable. Try again."
                self.showPanel();return
            }
        }
    }
    func finishInteraction() {showPanel()}
    func stopInteraction(returnToPanel:Bool=false) {
        guard interactionActive else {
            if returnToPanel {presentPanel()}
            return
        }
        interactionGeneration += 1
        interactionActive=false
        layers.values.forEach {layer in
            layer.scene.cancelPending()
            layer.overlay.ignoresMouseEvents=true;layer.overlay.interactive=false
        }
        updateStatusIcon()
        // Explicit exits hand keyboard focus to the panel without hiding the scene.
        // If focus cannot transfer (or the app deactivated), preserve the old
        // order-out fallback for any overlay that is still the key window.
        if returnToPanel {presentPanel()}
        layers.values.forEach {layer in
            if layer.overlay.isKeyWindow {layer.overlay.orderOut(nil)}
        }
        applyAll()
    }
    func selectDisplay(_ id:String) {
        guard layers[id] != nil,id != activeDisplayID else {return}
        stopInteraction()
        stopGreetings()
        activeDisplayID=id
        settings.preferredDisplayID=id
        save();updateGreetingSchedule()
    }
    func setTool(_ next:DeskTool) {
        guard next != tool else {return}
        tool=next
        if mode == .decorate {decorateTool=next}
        if mode == .play {playTool=next}
        applyAll()
    }
    func setColor(_ next:OrnamentColor) {color=next;applyAll()}
    func setMulticolorLights(_ value:Bool) {multicolorLights=value;applyAll()}
    func setSetting<T>(_ path:WritableKeyPath<WinterSettings,T>,_ value:T) {
        settings[keyPath:path]=value
        if !settings.decorationsVisible {interactionGeneration += 1;interactionActive=false;mode = .atmosphere;updateStatusIcon()}
        save();applyAll()
    }
    func setLightingMode(_ value:LightMode) {
        settings.lights=value != .off;settings.lightAnimation=value == .twinkle
        save();applyAll()
    }
    var canUndoSurprise:Bool {undoCompositions[activeDisplayID] != nil}
    func surpriseTree() {
        guard var c=settings.displays[activeDisplayID] else {return}
        undoCompositions[activeDisplayID]=c;c.surprise();settings.displays[activeDisplayID]=c;save();applyAll()
    }
    func undoSurprise() {
        guard let old=undoCompositions.removeValue(forKey:activeDisplayID),var c=settings.displays[activeDisplayID] else {return}
        c.ornaments=old.ornaments;c.garlands=old.garlands;settings.displays[activeDisplayID]=c;save();applyAll()
    }
    var selectedScale:Double {settings.displays[activeDisplayID]?.scale ?? 1}
    func setScale(_ value:Double) {
        guard var c=settings.displays[activeDisplayID] else {return}
        c.scale=value;c.sanitize();settings.displays[activeDisplayID]=c;save();applyAll()
    }
    func resetDecorations() {
        guard settings.displays[activeDisplayID] != nil else {return}
        let a=NSAlert();a.messageText="Reset this display?"
        a.informativeText="Replace your decorations and snowmen with the original festive tree."
        a.addButton(withTitle:"Reset");a.addButton(withTitle:"Cancel")
        if a.runModal() == .alertFirstButtonReturn {
            settings.displays[activeDisplayID] = .festive();layers[activeDisplayID]?.scene.clearEffects();save();applyAll()
        }
    }
    func undressTree() {
        guard var c=settings.displays[activeDisplayID] else {return}
        let a=NSAlert();a.messageText="Remove ornaments and garlands?"
        a.informativeText="Keep the tree and snowmen, and start decorating again."
        a.addButton(withTitle:"Remove");a.addButton(withTitle:"Cancel")
        if a.runModal() == .alertFirstButtonReturn {c.ornaments=[];c.garlands=[];settings.displays[activeDisplayID]=c;save();applyAll()}
    }
    func clearEffects() {layers.values.forEach {$0.scene.clearEffects()}}
    func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {try SMAppService.mainApp.unregister()}
            else {try SMAppService.mainApp.register()}
            if SMAppService.mainApp.status == .requiresApproval {notice="Approve Winter Desk in System Settings → General → Login Items."}
        } catch {notice=error.localizedDescription}
        openAtLogin=SMAppService.mainApp.status == .enabled
    }
    private func fitPanel(_ p:NSPanel,to bounds:NSRect) {
        let chrome=max(0,p.frame.height-p.contentRect(forFrameRect:p.frame).height)
        let height=max(1,min(560,bounds.height-chrome-16))
        let width=max(1,min(400,bounds.width-16))
        panelContentHeight=height;panelContentWidth=width
        if p.contentRect(forFrameRect:p.frame).size != NSSize(width:width,height:height) {
            p.setContentSize(NSSize(width:width,height:height))
        }
        let frame=p.frame
        p.setFrameOrigin(NSPoint(x:max(bounds.minX,min(frame.minX,bounds.maxX-frame.width)),
                                 y:max(bounds.minY,min(frame.minY,bounds.maxY-frame.height))))
    }
    @objc func togglePanel() {
        if let panel,panel.isVisible,panel.screen?.frame.contains(NSEvent.mouseLocation) == true {panel.orderOut(nil);stopInteraction()}
        else {showPanelFromPointer()}
    }
    private func showPanelFromPointer() {
        let point=NSEvent.mouseLocation
        let screen=NSScreen.screens.first(where: {$0.frame.contains(point)}) ?? NSScreen.main
        panelLaunchScreen=screen
        // Select the corresponding enabled scene; never silently change scope.
        if let screen,let key=layers.first(where: {$0.value.matches(screen)})?.key {selectDisplay(key)}
        showPanel()
    }
    @objc func showPanel() {stopInteraction(returnToPanel:true)}
    private func presentPanel() {
        openAtLogin=SMAppService.mainApp.status == .enabled
        if panel == nil {
            let p=NSPanel(contentRect:NSRect(x:0,y:0,width:400,height:540),styleMask:[.titled,.closable,.utilityWindow],backing:.buffered,defer:false)
            p.title="Winter Desk";p.isReleasedWhenClosed=false;p.hidesOnDeactivate=true;p.delegate=self
            p.contentViewController=NSHostingController(rootView:WinterDeskPanel(controller:self))
            p.center();panel=p
        }
        if let p=panel,let screen=panelLaunchScreen ?? p.screen ?? NSScreen.main {
            fitPanel(p,to:screen.visibleFrame)
            if panelLaunchScreen != nil {
                let bounds=screen.visibleFrame, frame=p.frame
                p.setFrameOrigin(NSPoint(x:bounds.midX-frame.width/2,y:bounds.midY-frame.height/2))
                fitPanel(p,to:bounds)
            }
        }
        panelLaunchScreen=nil
        NSApp.activate(ignoringOtherApps:true)
        panel?.makeKeyAndOrderFront(nil)
    }
    func windowWillClose(_ notification:Notification) {stopInteraction()}
    func quit() {NSApp.terminate(nil)}
}


@MainActor
struct WinterDeskPanel: View {
    @ObservedObject var controller:DeskController
    private let columns=[GridItem(.adaptive(minimum:94),spacing:8)]
    private var tools:[DeskTool] {
        switch controller.mode {
        case .atmosphere:return []
        case .decorate:return [.ornament,.lights,.tinsel,.star,.moveTree,.erase]
        case .play:return [.snowball,.snowman,.gift]
        }
    }
    private var hint:String {
        switch controller.mode {
        case .atmosphere:return "The desktop works normally. All decorations let clicks pass through."
        case .decorate:
            switch controller.tool {
            case .ornament:return "Click to hang a bauble or drag an existing ornament. Pick a colour below."
            case .lights:return "Click and drag across branches to draw a string of lights."
            case .tinsel:return "Drag across the tree to draw a tinsel garland."
            case .star:return "Click the tree to place a single sparkling star at the top."
            case .moveTree:return "Grab the tree and drag it to a new position."
            case .erase:return "Click a decoration or snowman to remove it."
            default:return "Select a tool and click the desktop."
            }
        case .play:
            switch controller.tool {
            case .snowman:return "Click the snow to add a ball. Click near it twice more to build a snowman."
            case .gift:return "Click a present beneath the tree to release a burst of festive stars."
            default:return "Click anywhere on the desktop to toss a snowball. Marks melt automatically."
            }
        }
    }
    private var toolPicker:some View {
        LazyVGrid(columns:columns,spacing:8) {
            ForEach(tools) {tool in
                Button {controller.setTool(tool)} label:{
                    VStack(spacing:5) {
                        Image(systemName:tool.symbol).font(.system(size:20))
                        Text(tool.rawValue).font(.caption)
                    }.frame(maxWidth:.infinity,minHeight:46)
                }.buttonStyle(.bordered)
                 .tint(controller.tool == tool ? .accentColor : .secondary)
                 .accessibilityAddTraits(controller.tool == tool ? .isSelected : [])
            }
        }
    }
    private var atmosphereSettings:some View {
        VStack(alignment:.leading,spacing:14) {
            Text("The desktop works normally. All decorations let clicks pass through.")
                .font(.callout).foregroundStyle(.secondary)
            Text("Atmosphere").font(.headline)
            Picker("Show on",selection:Binding(get:{controller.settings.effectiveDisplayScope},set:{controller.setDisplayScope($0)})) {
                ForEach(DisplayScope.allCases) {Text($0.rawValue).tag($0)}
            }.pickerStyle(.segmented)
            Text("Each display keeps its own composition.").font(.caption).foregroundStyle(.secondary)
            Toggle("Falling snow",isOn:Binding(get:{controller.settings.snowfall},set:{controller.setSetting(\.snowfall,$0)}))
            HStack {Text("Snow intensity");Slider(value:Binding(get:{controller.settings.snowfallDensity},set:{controller.setSetting(\.snowfallDensity,$0)}),in:0...1)}
                .disabled(!controller.settings.snowfall || controller.settings.reducedMotion)
            Picker("Tree lights",selection:Binding(get:{controller.settings.lightingMode},set:{controller.setLightingMode($0)})) {
                ForEach(LightMode.allCases) {Text($0.rawValue).tag($0)}
            }.pickerStyle(.segmented)
            Toggle("Wandering reindeer",isOn:Binding(get:{controller.settings.wanderingReindeer ?? false},set:{controller.setSetting(\.wanderingReindeer,Optional($0))}))
            Toggle("Above windows",isOn:Binding(get:{controller.settings.reindeerAboveWindows ?? false},set:{controller.setSetting(\.reindeerAboveWindows,Optional($0))}))
                .disabled(controller.settings.wanderingReindeer != true)
            Toggle("Occasional Christmas greeting",isOn:Binding(get:{controller.settings.festiveGreeting ?? false},set:{controller.setSetting(\.festiveGreeting,Optional($0))}))
            HStack {
                Text("A brief greeting every 4–9 minutes.").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("Preview",action:controller.previewGreeting).disabled(!controller.settings.decorationsVisible)
            }
            Toggle("Winter backdrop",isOn:Binding(get:{controller.settings.winterBackdrop},set:{controller.setSetting(\.winterBackdrop,$0)}))
            Toggle("Reduce motion",isOn:Binding(get:{controller.settings.reducedMotion},set:{controller.setSetting(\.reducedMotion,$0)}))
        }
    }
    private var displayPicker:some View {
        Picker("Display",selection:Binding(get:{controller.activeDisplayID},set:{controller.selectDisplay($0)})) {
            if controller.displays.isEmpty {Text("Unavailable").tag("")}
            ForEach(controller.displays) {Text($0.name).tag($0.id)}
        }.disabled(controller.displays.count<2 || !controller.settings.decorationsVisible)
    }
    private var decorationSettings:some View {
        VStack(alignment:.leading,spacing:12) {
            Group {
                Text("Decoration colour").font(.subheadline.weight(.semibold))
                HStack(spacing:12) {
                    ForEach(OrnamentColor.allCases) {color in
                        Button {controller.setColor(color)} label:{
                            Circle().fill(Color(nsColor:color.native)).frame(width:24,height:24)
                                .overlay(Circle().strokeBorder(controller.color==color ? Color.primary : .clear,lineWidth:2))
                                .padding(3)
                        }.buttonStyle(.plain)
                        .accessibilityLabel(color.rawValue)
                        .accessibilityAddTraits(controller.color==color ? .isSelected : [])
                    }
                }
            }.disabled(![.ornament,.star,.lights,.tinsel].contains(controller.tool) || (controller.tool == .lights && controller.multicolorLights))
            Toggle("Multicolor lights",isOn:Binding(get:{controller.multicolorLights},set:{controller.setMulticolorLights($0)}))
                .opacity(controller.tool == .lights ? 1 : 0)
                .disabled(controller.tool != .lights)
                .accessibilityHidden(controller.tool != .lights)
            Divider()
            Text("Tree").font(.headline)
            HStack {Text("Size");Slider(value:Binding(get:{controller.selectedScale},set:{controller.setScale($0)}),in:0.55...1.5)}
            Toggle("Presents under the tree",isOn:Binding(get:{controller.settings.presentsVisible},set:{controller.setSetting(\.presents,Optional($0))}))
            HStack {
                Button {controller.surpriseTree()} label:{Label("Surprise me",systemImage:"sparkles")}
                Button("Undo",action:controller.undoSurprise).disabled(!controller.canUndoSurprise)
                Spacer()
            }
            HStack {
                Button("Undress tree",action:controller.undressTree)
                Button("Reset",action:controller.resetDecorations)
            }
        }
    }
    var body:some View {
        VStack(alignment:.leading,spacing:14) {
            HStack(spacing:10) {
                Image(systemName:"snowflake").font(.system(size:25,weight:.semibold)).foregroundStyle(.cyan)
                VStack(alignment:.leading,spacing:2) {
                    Text("Winter Desk").font(.title2.weight(.semibold))
                    Text("A little winter magic").foregroundStyle(.secondary).font(.caption)
                }
                Spacer()
                Toggle("",isOn:Binding(get:{controller.settings.decorationsVisible},set:{controller.setSetting(\.decorationsVisible,$0)}))
                    .labelsHidden().toggleStyle(.switch).accessibilityLabel("Show winter decorations")
            }
            Divider()
            Picker("Mode",selection:Binding(get:{controller.mode},set:{controller.setMode($0)})) {
                ForEach(DeskMode.allCases) {Text($0.rawValue).tag($0)}
            }.pickerStyle(.segmented).disabled(!controller.settings.decorationsVisible)
            displayPicker
            ScrollView {
                VStack(alignment:.leading,spacing:14) {
                    if controller.mode == .atmosphere {
                        atmosphereSettings
                    } else {
                        toolPicker
                        Text(hint).font(.callout).foregroundStyle(.secondary)
                            .fixedSize(horizontal:false,vertical:true)
                            .frame(maxWidth:.infinity,minHeight:44,alignment:.leading)
                        if controller.mode == .decorate {
                            decorationSettings
                        } else {
                            Text("Enable presents in Decorate first.").font(.caption).foregroundStyle(.secondary)
                                .opacity(controller.tool == .gift && !controller.settings.presentsVisible ? 1 : 0)
                                .accessibilityHidden(controller.tool != .gift || controller.settings.presentsVisible)
                            Button("Clear snowballs and effects",action:controller.clearEffects)
                        }
                        // Display selection stays above the scroll view.
                    }
                }.padding(.trailing,10)
            }
            .frame(maxHeight:.infinity)
            .disabled(!controller.settings.decorationsVisible)
            if controller.mode != .atmosphere {
                HStack {
                    if controller.interactionActive {
                        Button("Finish · Esc",action:controller.finishInteraction).buttonStyle(.bordered)
                    } else {
                        Text("Esc exits desktop mode").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button(controller.interactionActive ? "Return to desktop" : "Start on desktop",action:controller.beginInteraction)
                        .buttonStyle(.borderedProminent)
                        .disabled(controller.displays.isEmpty || (controller.tool == .gift && !controller.settings.presentsVisible))
                }
            }
            Divider()
            Text(controller.notice ?? " ").font(.caption).foregroundStyle(.secondary).lineLimit(2).frame(minHeight:14).accessibilityHidden(controller.notice == nil)
            HStack {
                Toggle("Open at login",isOn:Binding(get:{controller.openAtLogin},set:{_ in controller.toggleLogin()}))
                    .controlSize(.small)
                Spacer()
                Text(Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "0.1.0")
                    .font(.caption).foregroundStyle(.secondary)
                Button("Quit",action:controller.quit)
            }
        }.padding(16).frame(width:controller.panelContentWidth,height:controller.panelContentHeight)
    }
}

@main
struct WinterDesk {
    @MainActor static func main() {
        let bundleID=Bundle.main.bundleIdentifier ?? "com.local.WinterDesk"
        if NSRunningApplication.runningApplications(withBundleIdentifier:bundleID)
            .contains(where:{$0.processIdentifier != ProcessInfo.processInfo.processIdentifier && !$0.isTerminated}) {return}
        let app=NSApplication.shared
        let controller=DeskController()
        app.delegate=controller
        app.run()
        withExtendedLifetime(controller) {}
    }
}
