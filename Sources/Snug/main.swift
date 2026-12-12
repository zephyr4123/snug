// Snug：用手机通过 UU远程 用 Mac 时，窗口铺满手机、字够大、手势顺手。
// 这里只负责按启动模式组装；各模式见 LaunchMode（SnugCore）
import AppKit
import SnugCore
import SnugSystem

let mode: LaunchMode
do {
    mode = try LaunchMode.parse(Array(CommandLine.arguments.dropFirst()))
} catch {
    let remotes = MainActor.assumeIsolated { Remotes.names }
    FileHandle.standardError.write(Data("\(error)\n\n\(LaunchMode.usage(remotes: remotes))\n".utf8))
    exit(2)
}

/// 帮手进程：做一件事，记一行，用退出码告诉主程序成没成
func runAsHelper(_ work: () -> (line: String, ok: Bool)) -> Never {
    Log.setSink(FileLogSink(url: SnugPaths.standard.logFile, processTag: "帮手"))
    let (line, ok) = work()
    Log.info(line)
    Log.flush()
    exit(ok ? 0 : 1)
}

switch mode {
case .render(let target, let output):
    // 只渲染 PNG：不建 AppController、不起远控适配器、不碰屏幕和窗口
    exit(MainActor.assumeIsolated { Renderer.run(target, output: output) } ? 0 : 1)
case .dumpRemote(let name):
    exit(MainActor.assumeIsolated { Remotes.dump(name) })
case .checkRemote(let name, let hours):
    exit(MainActor.assumeIsolated { Remotes.check(name, hours: hours) })
case .probeScreens(let screens):
    // 实测用：不建 AppController、不起远控适配器，只管实验屏。虚拟屏要在跑着的 GUI 进程里才上线
    let app = NSApplication.shared
    let probe = MainActor.assumeIsolated { ScreenProbe(screens: screens) }
    app.delegate = probe
    app.setActivationPolicy(.accessory)
    app.run()
case .setMode(let display, let target):
    runAsHelper {
        let outcome = DisplayMode.apply(target, to: display)
        return ("切屏幕 #\(display) 到 \(target)：\(outcome)", outcome == .switched)
    }
case .turnOn(let display):
    runAsHelper {
        let result = Lid.turnOn(display)
        return ("开内建屏 #\(display)：\(result == .success ? "已打开" : "没打开（CGError=\(result.rawValue)）")", result == .success)
    }
case .app, .previewScreens:
    let paths = SnugPaths.standard
    Log.setSink(FileLogSink(url: paths.logFile))
    let app = NSApplication.shared
    let delegate = MainActor.assumeIsolated { AppDelegate(paths: paths, preview: mode == .previewScreens) }
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
}
