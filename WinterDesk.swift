import AppKit
import SwiftUI
import SpriteKit
import ServiceManagement

final class DesktopWindow: NSWindow {
    var interactive = false
    override var canBecomeKey: Bool { interactive }
    override var canBecomeMain: Bool { false }
}
struct DisplayChoice: Identifiable {
    let id: String
    let name: String
}
@MainActor
final class DesktopLayer {
    let backdrop: DesktopWindow
    let overlay: DesktopWindow
    let view: SKView
    let scene: WinterScene
    init(screen: NSScreen) {
        let bounds=screen.visibleFrame
        backdrop=DesktopWindow(contentRect:screen.frame,styleMask:.borderless,backing:.buffered,defer:false)
        backdrop.level=NSWindow.Level(rawValue:Int(CGWindowLevelForKey(.desktopWindow))+1)
        backdrop.contentView=WinterBackdrop(frame:NSRect(origin:.zero,size:screen.frame.size))
        backdrop.backgroundColor = .black
        backdrop.ignoresMouseEvents=true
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
        view=SKView(frame:NSRect(origin:.zero,size:bounds.size))
        view.allowsTransparency=true
        view.preferredFramesPerSecond=30
        view.ignoresSiblingOrder=false
        scene=WinterScene(size:bounds.size);scene.scaleMode = .resizeFill
        overlay.contentView=view
        view.presentScene(scene)
    }
    func shutdown() {
        overlay.ignoresMouseEvents=true;overlay.orderOut(nil);overlay.close()
        backdrop.orderOut(nil);backdrop.close();view.presentScene(nil)
    }
}

@MainActor
final class DeskController: NSObject, NSApplicationDelegate, NSWindowDelegate, ObservableObject {
    @Published private(set) var settings=WinterSettings.load(from:UserDefaults.standard.data(forKey:"winterDesk.settings.v1"))
    @Published private(set) var mode:DeskMode = .atmosphere
    @Published private(set) var tool:DeskTool = .ornament
    @Published var color:OrnamentColor = .ruby
    @Published private(set) var displays:[DisplayChoice]=[]
    @Published var activeDisplayID=""
    @Published var openAtLogin=false
    @Published var notice:String?
    private var layers:[String:DesktopLayer]=[:]
    private var statusItem:NSStatusItem!
    private var panel:NSPanel?
    private var localMonitor:Any?
    private var observer:NSObjectProtocol?


    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        statusItem=NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
        statusItem.autosaveName="WinterDesk.control"
        statusItem.isVisible=true
        statusItem.button?.image=NSImage(systemSymbolName:"snowflake",accessibilityDescription:"Winter Desk")
        statusItem.button?.image?.isTemplate=true
        statusItem.button?.target=self;statusItem.button?.action=#selector(showPanel)
        statusItem.button?.toolTip="Winter Desk"
        observer=NotificationCenter.default.addObserver(forName:NSApplication.didChangeScreenParametersNotification,object:nil,queue:.main) { [weak self] _ in
            Task { @MainActor in self?.rebuildDisplays() }
        }
        localMonitor=NSEvent.addLocalMonitorForEvents(matching:.keyDown) { [weak self] event in
            if event.keyCode==53,let self,self.mode != .atmosphere {self.setMode(.atmosphere);return nil}
            return event
        }
        rebuildDisplays()
        if !UserDefaults.standard.bool(forKey:"winterDesk.hasLaunched") {
            UserDefaults.standard.set(true,forKey:"winterDesk.hasLaunched");showPanel()
        }
    }
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool)->Bool {
        statusItem.isVisible=true;showPanel();return true
    }
    func applicationDidResignActive(_ notification:Notification) {
        // A different app gaining focus must never leave the desktop input captured.
        if mode != .atmosphere {setMode(.atmosphere)}
    }
    func applicationWillTerminate(_ notification:Notification) {
        if let localMonitor {NSEvent.removeMonitor(localMonitor)}
        if let observer {NotificationCenter.default.removeObserver(observer)}
        save()
        layers.values.forEach {$0.shutdown()}
    }
    private func id(for screen:NSScreen)->String {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.stringValue ?? screen.localizedName
    }
    private func rebuildDisplays() {
        setMode(.atmosphere)
        layers.values.forEach {$0.shutdown()};layers=[:]
        let all=NSScreen.screens
        displays=all.map {DisplayChoice(id:id(for:$0),name:$0.localizedName)}
        if !displays.contains(where:{$0.id==activeDisplayID}) {activeDisplayID=displays.first?.id ?? ""}
        for screen in all {
            let key=id(for:screen)
            let layer=DesktopLayer(screen:screen)
            layer.scene.onChange={ [weak self] composition in
                guard let self else {return}
                self.settings.displays[key]=composition
                self.save()
            }
            layer.scene.onEscape={ [weak self] in self?.setMode(.atmosphere) }
            layers[key]=layer
            if settings.displays[key] == nil {settings.displays[key] = .festive()}
        }
        save();applyAll()
    }
    private func save() {
        if let data=try? JSONEncoder().encode(settings) {UserDefaults.standard.set(data,forKey:"winterDesk.settings.v1")}
    }
    private func applyAll() {
        for (key,layer) in layers {
            layer.scene.configure(settings.displays[key] ?? .festive(),settings:settings,mode:mode,tool:tool,color:color)
            let editing=mode != .atmosphere && settings.decorationsVisible
            layer.overlay.interactive=editing
            layer.overlay.ignoresMouseEvents = !editing
            if settings.decorationsVisible {
                layer.view.isPaused=false;layer.overlay.orderFrontRegardless()
            } else {layer.view.isPaused=true;layer.overlay.orderOut(nil)}
            if settings.winterBackdrop && settings.decorationsVisible {layer.backdrop.orderFrontRegardless()}
            else {layer.backdrop.orderOut(nil)}
        }
    }
    func setMode(_ next:DeskMode) {
        guard settings.decorationsVisible || next == .atmosphere else {return}
        mode=next
        if next == .decorate && (tool == .snowball || tool == .snowman) {tool = .ornament}
        if next == .play {tool = .snowball}
        layers.values.forEach {$0.scene.cancelPending()};applyAll()
    }
    func setTool(_ next:DeskTool) {
        tool=next;applyAll()
    }
    func setColor(_ next:OrnamentColor) {color=next;applyAll()}
    func setSetting<T>(_ path:WritableKeyPath<WinterSettings,T>,_ value:T) {
        settings[keyPath:path]=value
        if !settings.decorationsVisible {mode = .atmosphere}
        save();applyAll()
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
    @objc func showPanel() {
        openAtLogin=SMAppService.mainApp.status == .enabled
        if panel == nil {
            let p=NSPanel(contentRect:NSRect(x:0,y:0,width:400,height:540),styleMask:[.titled,.closable,.utilityWindow],backing:.buffered,defer:false)
            p.title="Winter Desk";p.isReleasedWhenClosed=false;p.hidesOnDeactivate=true;p.delegate=self
            p.contentViewController=NSHostingController(rootView:WinterDeskPanel(controller:self))
            p.center();panel=p
        }
        NSApp.activate(ignoringOtherApps:true)
        panel?.makeKeyAndOrderFront(nil)
    }
    func windowWillClose(_ notification:Notification) {setMode(.atmosphere)}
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
        case .play:return [.snowball,.snowman]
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
            case .star:return "Click the treetop to place a sparkling star."
            case .moveTree:return "Drag the tree anywhere on the desktop."
            case .erase:return "Click a decoration or snowman to remove it."
            default:return "Select a tool and click the desktop."
            }
        case .play:
            return controller.tool == .snowman ? "Click the snow to add a ball. Click near it twice more to build a snowman." : "Click anywhere on the desktop to toss a snowball. Marks melt automatically."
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
            ScrollView {
                VStack(alignment:.leading,spacing:14) {
                    if controller.mode != .atmosphere {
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
                    Text(hint).font(.callout).foregroundStyle(.secondary)
                        .fixedSize(horizontal:false,vertical:true)
                        .frame(maxWidth:.infinity,alignment:.leading)
                    if controller.mode == .decorate {
                        Text("Ornament colour").font(.subheadline.weight(.semibold))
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
                    }
                    if controller.mode != .atmosphere {
                        Button("Finish · Esc") {controller.setMode(.atmosphere)}
                            .buttonStyle(.borderedProminent)
                            .frame(maxWidth:.infinity,alignment:.trailing)
                    }
                    Divider()
                    Text("Atmosphere").font(.headline)
                    Toggle("Falling snow",isOn:Binding(get:{controller.settings.snowfall},set:{controller.setSetting(\.snowfall,$0)}))
                    HStack {Text("Snow intensity");Slider(value:Binding(get:{controller.settings.snowfallDensity},set:{controller.setSetting(\.snowfallDensity,$0)}),in:0...1)}
                        .disabled(!controller.settings.snowfall || controller.settings.reducedMotion)
                    Toggle("Twinkling lights",isOn:Binding(get:{controller.settings.lights},set:{controller.setSetting(\.lights,$0)}))
                    Toggle("Winter backdrop",isOn:Binding(get:{controller.settings.winterBackdrop},set:{controller.setSetting(\.winterBackdrop,$0)}))
                    Toggle("Reduce motion",isOn:Binding(get:{controller.settings.reducedMotion},set:{controller.setSetting(\.reducedMotion,$0)}))
                    Divider()
                    Text("Composition").font(.headline)
                    if controller.displays.count>1 {
                        Picker("Display",selection:$controller.activeDisplayID) {
                            ForEach(controller.displays) {Text($0.name).tag($0.id)}
                        }
                    }
                    HStack {Text("Tree size");Slider(value:Binding(get:{controller.selectedScale},set:{controller.setScale($0)}),in:0.55...1.5)}
                    HStack {
                        Button("Undress tree",action:controller.undressTree)
                        Button("Reset",action:controller.resetDecorations)
                        Spacer();Button("Clear snowballs",action:controller.clearEffects)
                    }
                }.padding(.trailing,10)
            }
            .frame(maxHeight:455)
            Divider()
            if let notice=controller.notice {Text(notice).font(.caption).foregroundStyle(.secondary)}
            HStack {
                Toggle("Open at login",isOn:Binding(get:{controller.openAtLogin},set:{_ in controller.toggleLogin()}))
                    .controlSize(.small)
                Spacer()
                Text(Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "0.1.0")
                    .font(.caption).foregroundStyle(.secondary)
                Button("Quit",action:controller.quit)
            }
        }.padding(16).frame(width:400).frame(minHeight:400)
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
