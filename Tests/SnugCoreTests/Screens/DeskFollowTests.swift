import CoreGraphics
import Foundation
import Testing
@testable import SnugCore

// 屏上露着的窗口，它的 App 又开出一个窗口（微信点开图片弹出「图片和视频」）：跟上屏；
// 跟上来的窗口关了，回到原来那个窗口，不落回 App 资源库

private let wechat = WindowInfo(key: WindowKey(pid: 30, id: 40), app: "微信", bundleID: "com.tencent.xinWeChat", title: "微信")
private let wechatHome = CGRect(x: 205, y: 157, width: 943, height: 647)
private let viewer = WindowInfo(key: WindowKey(pid: 30, id: 41), app: "微信", bundleID: "com.tencent.xinWeChat", title: "图片和视频")
/// 微信把看图窗口开在 Mac 原本的主屏上（12-01 日志实测）
private let viewerHome = CGRect(x: 75, y: 55, width: 1436, height: 839)
private let history = WindowInfo(key: WindowKey(pid: 30, id: 42), app: "微信", bundleID: "com.tencent.xinWeChat", title: "聊天记录")
private let historyHome = CGRect(x: 300, y: 120, width: 700, height: 600)
/// 电脑屏：第二块屏
private let second = ScreenID("second")
private let secondSpec = ScreenSpec(name: "Snug 第二块", productID: ScreenSpec.portraitProductID,
                                    serials: [200_100_000, 200_100_001, 200_100_002], maxPixels: ScreenFit.portraitPixels)

extension Rig {
    /// 远程中、微信主窗口放在手机屏上
    func wechatPlaced() async {
        windows.add(wechat.key, frame: wechatHome, info: wechat)
        await ready()
        desk.setRemote(true)
        await pull(wechat)
        journal.clear()
    }

    /// 每拍看一次屏上窗口的 App 开没开出新窗口
    func followNewWindows() async {
        desk.followNewWindows()
        await desk.idle()
    }
}

@MainActor
@Suite("跟上 App 新开的窗口 DeskSet")
struct DeskFollowTests {
    @Test("屏上的 App 开出新窗口：原来那个放回原位，新窗口跟上屏，原位记它开出来的地方")
    func followsNewWindow() async throws {
        let rig = try Rig()
        await rig.wechatPlaced()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        await rig.followNewWindows()
        #expect(rig.desk.state.placed?.window == viewer)
        #expect(!rig.desk.state.listVisible)
        #expect(rig.windows.window(wechat.key)?.frame == wechatHome)
        #expect(rig.record?.original == viewerHome)
    }

    @Test("跟上来的窗口在 Snug 之外关了：回到原来那个窗口")
    func returnsWhenClosedOutside() async throws {
        let rig = try Rig()
        await rig.wechatPlaced()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        await rig.followNewWindows()
        await rig.vanishPlaced(viewer)
        #expect(rig.desk.state.placed?.window == wechat)
        #expect(!rig.desk.state.listVisible)
        #expect(rig.record?.original == wechatHome)
    }

    @Test("跟上来的窗口被 App 收起来了（微信点关闭）：同样回到原来那个窗口")
    func returnsWhenWithdrawn() async throws {
        let rig = try Rig()
        await rig.wechatPlaced()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        await rig.followNewWindows()
        rig.windows.withdraw(viewer.key)
        rig.desk.verifyPlacement()
        await rig.desk.idle()
        #expect(rig.desk.state.placed?.window == wechat)
    }

    @Test("手机上点跟上来的窗口的关闭按钮：放回、关掉，再回到原来那个窗口")
    func returnsAfterCloseButton() async throws {
        let rig = try Rig()
        await rig.wechatPlaced()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        await rig.followNewWindows()
        rig.desk.closePlaced(window: viewer.key.id)
        await rig.desk.idle()
        #expect(rig.windows.window(viewer.key) == nil)
        #expect(rig.desk.state.placed?.window == wechat)
        #expect(rig.leftBehind.isEmpty)
    }

    @Test("在 App 资源库里关掉它：留在资源库，不跳回原来那个窗口")
    func libraryCloseStaysInLibrary() async throws {
        let rig = try Rig()
        await rig.wechatPlaced()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        await rig.followNewWindows()
        rig.desk.showList()
        rig.desk.close(viewer)
        await rig.desk.idle()
        #expect(rig.desk.state.placed == nil)
        #expect(rig.desk.state.listVisible)
    }

    @Test("一层套一层（聊天记录里点开图片）：关一层退一层")
    func nestedTrail() async throws {
        let rig = try Rig()
        await rig.wechatPlaced()
        rig.windows.add(history.key, frame: historyHome, info: history)
        await rig.followNewWindows()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        await rig.followNewWindows()
        #expect(rig.desk.state.placed?.window == viewer)
        await rig.vanishPlaced(viewer)
        #expect(rig.desk.state.placed?.window == history)
        await rig.vanishPlaced(history)
        #expect(rig.desk.state.placed?.window == wechat)
    }

    @Test("要回去的窗口也已经关了：再往前找，都没了就回到资源库")
    func trailSkipsClosed() async throws {
        let rig = try Rig()
        await rig.wechatPlaced()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        await rig.followNewWindows()
        rig.windows.vanish(wechat.key)
        await rig.vanishPlaced(viewer)
        #expect(rig.desk.state.placed == nil)
        #expect(rig.desk.state.listVisible)
    }

    @Test("放上来时就开着的窗口不算新开的")
    func existingWindowsIgnored() async throws {
        let rig = try Rig()
        rig.windows.add(history.key, frame: historyHome, info: history)
        await rig.wechatPlaced()
        await rig.followNewWindows()
        #expect(rig.desk.state.placed?.window == wechat)
        #expect(rig.journal.all.isEmpty)
    }

    @Test("别的 App 开出的窗口不跟")
    func otherAppIgnored() async throws {
        let rig = try Rig()
        await rig.wechatPlaced()
        let other = WindowInfo(key: WindowKey(pid: 31, id: 60), app: "飞书", bundleID: "com.bytedance.lark", title: "飞书")
        rig.windows.add(other.key, frame: historyHome, info: other)
        await rig.followNewWindows()
        #expect(rig.desk.state.placed?.window == wechat)
    }

    @Test("露着 App 资源库时开出来的不跟，回到窗口以后也不再补跟")
    func listVisibleIgnored() async throws {
        let rig = try Rig()
        await rig.wechatPlaced()
        rig.desk.showList()
        await rig.desk.idle()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        await rig.followNewWindows()
        #expect(rig.desk.state.listVisible)
        rig.desk.returnToPlaced()
        await rig.desk.idle()
        await rig.followNewWindows()
        #expect(rig.desk.state.placed?.window == wechat)
    }

    @Test("没在远程（常驻的主屏远程结束后）不跟：本机的人开的窗口不拽到看不见的屏上")
    func notRemoteIgnored() async throws {
        let rig = try Rig()
        await rig.wechatPlaced()
        rig.desk.setRemote(false)
        await rig.desk.idle()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        await rig.followNewWindows()
        #expect(rig.desk.state.placed?.window == wechat)
    }

    @Test("跟上之后用户自己换了别的窗口：足迹清空，那个窗口关了不跳回微信")
    func manualPlaceClearsTrail() async throws {
        let rig = try Rig()
        await rig.wechatPlaced()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        await rig.followNewWindows()
        await rig.pull(ghostty)
        await rig.vanishPlaced(ghostty)
        #expect(rig.desk.state.placed == nil)
    }

    @Test("同一个窗口收起来又拿出来（看下一张图时微信可能重用看图窗口）：算新开的，再跟一次")
    func reshownWindowFollowedAgain() async throws {
        let rig = try Rig()
        await rig.wechatPlaced()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        await rig.followNewWindows()
        rig.windows.withdraw(viewer.key)
        rig.desk.verifyPlacement()
        await rig.desk.idle()
        #expect(rig.desk.state.placed?.window == wechat)
        await rig.followNewWindows()   // 这一拍看到它不在
        rig.windows.unhide(viewer.key)
        await rig.followNewWindows()
        #expect(rig.desk.state.placed?.window == viewer)
    }
    @Test("电脑屏上挪过来的窗口不算新开的：不从电脑屏上抢到手机屏")
    func broughtWindowNotFollowed() async throws {
        let rig = try Rig()
        rig.windows.add(wechat.key, frame: wechatHome, info: wechat)
        rig.windows.add(history.key, frame: historyHome, minimized: true, info: history)
        rig.set.setWishes([rig.desk.wish, ScreenWish(id: second, spec: secondSpec, fit: .standard, behavior: .computer)])
        await rig.set.idle()
        rig.desk.setRemote(true)
        await rig.pull(wechat)
        rig.set.pull(history, on: second)
        await rig.set.idle()
        #expect(rig.set.state.desks[second]?.brought.contains(history.key) == true)
        await rig.followNewWindows()
        #expect(rig.desk.state.placed?.window == wechat)
        #expect(rig.set.state.desks[second]?.brought.contains(history.key) == true)
    }

    @Test("远程结束后（常驻的主屏）跟上来的窗口才关：不回到原来那个，本机的人看不见那块屏")
    func noReturnAfterRemoteEnds() async throws {
        let rig = try Rig()
        await rig.wechatPlaced()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        await rig.followNewWindows()
        rig.desk.setRemote(false)
        await rig.desk.idle()
        await rig.vanishPlaced(viewer)
        #expect(rig.desk.state.placed == nil)
    }

    @Test("手机上关跟上来的窗口时问「要存储吗」：答完关上，照样回到原来那个窗口")
    func returnsAfterSavePrompt() async throws {
        let rig = try Rig()
        await rig.wechatPlaced()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        await rig.followNewWindows()
        rig.windows.onClose(viewer.key, .asks(after: 1, save: true))
        rig.desk.closePlaced(window: viewer.key.id)
        await rig.desk.idle()
        rig.desk.verifyPlacement()
        await rig.desk.idle()
        #expect(rig.windows.window(viewer.key) == nil)
        #expect(rig.desk.state.placed?.window == wechat)
    }

    @Test("同一个 App 的别的窗口换到别的桌面空间、又换回来：不算新开的")
    func spaceSwitchNotFollowed() async throws {
        let rig = try Rig()
        rig.windows.add(history.key, frame: historyHome, info: history)
        await rig.wechatPlaced()
        await rig.followNewWindows()
        rig.windows.hide(history.key)   // 不在屏上、窗口还在、辅助功能照样给出：和在别的桌面空间一样
        await rig.followNewWindows()
        rig.windows.unhide(history.key)
        await rig.followNewWindows()
        #expect(rig.desk.state.placed?.window == wechat)
    }

    @Test("同一个 App 的别的窗口被收起来、又拿出来（重用的看图窗口）：算新开的，跟上")
    func withdrawnSiblingReshownFollowed() async throws {
        let rig = try Rig()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        await rig.wechatPlaced()
        await rig.followNewWindows()
        rig.windows.withdraw(viewer.key)
        await rig.followNewWindows()
        rig.windows.unhide(viewer.key)
        await rig.followNewWindows()
        #expect(rig.desk.state.placed?.window == viewer)
    }

    @Test("跟上、退回之后，原来在别的桌面空间的窗口换回来：照样不算新开的")
    func spaceSwitchSurvivesFollow() async throws {
        let rig = try Rig()
        rig.windows.add(history.key, frame: historyHome, info: history)
        await rig.wechatPlaced()
        rig.windows.hide(history.key)   // 换到了别的桌面空间
        await rig.followNewWindows()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        await rig.followNewWindows()
        await rig.vanishPlaced(viewer)
        #expect(rig.desk.state.placed?.window == wechat)
        rig.windows.unhide(history.key)
        await rig.followNewWindows()
        #expect(rig.desk.state.placed?.window == wechat)
    }

    @Test("别的 App 关窗口时问「要存储吗」放上屏，答完：留在资源库，不顺着足迹跳回去")
    func unrelatedAskingClearsTrail() async throws {
        let rig = try Rig()
        await rig.wechatPlaced()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        await rig.followNewWindows()
        rig.windows.onClose(finder.key, .asks(after: 1, save: true))
        rig.desk.close(finder)
        await rig.desk.idle()
        rig.desk.verifyPlacement()
        await rig.desk.idle()
        #expect(rig.windows.window(finder.key) == nil)
        #expect(rig.desk.state.placed == nil)
    }

    @Test("在资源库里关跟上来的窗口、问了「要存储吗」：答完留在资源库")
    func libraryCloseWithPromptStaysInLibrary() async throws {
        let rig = try Rig()
        await rig.wechatPlaced()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        await rig.followNewWindows()
        rig.windows.onClose(viewer.key, .asks(after: 1, save: true))
        rig.desk.showList()
        rig.desk.close(viewer)
        await rig.desk.idle()
        rig.desk.verifyPlacement()
        await rig.desk.idle()
        #expect(rig.windows.window(viewer.key) == nil)
        #expect(rig.desk.state.placed == nil)
    }

    @Test("新窗口刚开出来辅助功能一时没给出：下一拍给出了照样跟上；一直不给的（面板）几拍后不再问")
    func newWindowResolvedLater() async throws {
        let rig = try Rig()
        await rig.wechatPlaced()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        rig.windows.setStandard(viewer.key, false)
        await rig.followNewWindows()
        #expect(rig.desk.state.placed?.window == wechat)
        rig.windows.setStandard(viewer.key, true)
        await rig.followNewWindows()
        #expect(rig.desk.state.placed?.window == viewer)

        let panel = try Rig()
        await panel.wechatPlaced()
        panel.windows.add(history.key, frame: historyHome, info: history)
        panel.windows.setStandard(history.key, false)
        for _ in 0..<Desk.unresolvedTries { await panel.followNewWindows() }
        panel.windows.setStandard(history.key, true)
        await panel.followNewWindows()
        #expect(panel.desk.state.placed?.window == wechat)
    }

    @Test("微信卡住（载大图、视频时辅助功能什么都不给）：隔得越来越久再问，不每拍等超时；缓过来后照样跟上，不放弃")
    func hungAppBacksOff() async throws {
        let rig = try Rig()
        await rig.wechatPlaced()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        rig.windows.setStandard(wechat.key, false)   // 读数里连屏上那个窗口都没有：App 卡住了
        rig.windows.shownReads.withLock { $0 = 0 }
        for _ in 0..<20 {   // 卡 10 秒，每拍 0.5 秒
            await rig.followNewWindows()
            rig.timeline.advance(0.5)
        }
        #expect(rig.windows.shownReads.withLock { $0 } <= 5)
        #expect(rig.desk.state.placed?.window == wechat)
        rig.windows.setStandard(wechat.key, true)
        rig.timeline.advance(Desk.maxReadBackoff)
        await rig.followNewWindows()
        #expect(rig.desk.state.placed?.window == viewer)
    }

    @Test("卡住时退避到 8 秒，那个没见过的窗口关了、App 缓过来：退避清零，下一个新窗口马上跟上")
    func backoffResetsWhenUnseenGone() async throws {
        let rig = try Rig()
        await rig.wechatPlaced()
        let flash = WindowInfo(key: WindowKey(pid: 30, id: 44), app: "微信", bundleID: "com.tencent.xinWeChat", title: "加载中")
        rig.windows.add(flash.key, frame: viewerHome, info: flash)
        rig.windows.setStandard(wechat.key, false)
        for wait in [1.0, 2, 4, 0] {   // 每次等到该再问的时候：退避 1 → 2 → 4 → 8 秒
            await rig.followNewWindows()
            rig.timeline.advance(wait)
        }
        rig.windows.vanish(flash.key)
        rig.windows.setStandard(wechat.key, true)
        await rig.followNewWindows()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        await rig.followNewWindows()
        #expect(rig.desk.state.placed?.window == viewer)
    }

    @Test("在手机上关跟上来的窗口、还没关上时又点了张卡片却没放成：关上后不跳回原来那个，用户已经选了别的")
    func failedPickAfterCloseForgetsTrail() async throws {
        let rig = try Rig()
        await rig.wechatPlaced()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        await rig.followNewWindows()
        rig.windows.onClose(viewer.key, .stalls)
        rig.windows.vanish(viewer.key, at: rig.timeline.now + 2)   // 按了关闭，2 秒后才关上
        rig.windows.vanish(finder.key)
        rig.desk.closePlaced(window: viewer.key.id)
        rig.desk.pull(finder)   // 点到刚关掉的卡片
        await rig.desk.idle()
        #expect(rig.windows.window(viewer.key) == nil)
        #expect(rig.desk.state.placed == nil)
    }

    @Test("同一个 App 在别的桌面空间开着几个窗口：接着放它的窗口时一次问完收没收起来，不逐个问")
    func carriedSeenAsksOnce() async throws {
        let rig = try Rig()
        let other = WindowInfo(key: WindowKey(pid: 30, id: 43), app: "微信", bundleID: "com.tencent.xinWeChat", title: "文件传输助手")
        rig.windows.add(history.key, frame: historyHome, info: history)
        rig.windows.add(other.key, frame: historyHome, info: other)
        await rig.wechatPlaced()
        rig.windows.hide(history.key)
        rig.windows.hide(other.key)
        await rig.followNewWindows()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        rig.windows.singleWithdrawnAsks.withLock { $0 = 0 }
        await rig.followNewWindows()
        #expect(rig.desk.state.placed?.window == viewer)
        #expect(rig.windows.singleWithdrawnAsks.withLock { $0 } == 0)
        rig.windows.unhide(history.key)
        rig.windows.unhide(other.key)
        await rig.followNewWindows()
        #expect(rig.desk.state.placed?.window == viewer)
    }

    @Test("跟上之后又点了它自己（搜索页里点屏上那个窗口）：足迹留着，关了照样回到原来那个")
    func repickKeepsTrail() async throws {
        let rig = try Rig()
        await rig.wechatPlaced()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        await rig.followNewWindows()
        rig.desk.showList()
        await rig.pull(viewer)
        await rig.vanishPlaced(viewer)
        #expect(rig.desk.state.placed?.window == wechat)
    }

    @Test("跟上之后点了一张刚关掉的卡片（没放成）：足迹留着，跟上来的窗口关了照样回去")
    func failedPickKeepsTrail() async throws {
        let rig = try Rig()
        await rig.wechatPlaced()
        rig.windows.add(viewer.key, frame: viewerHome, info: viewer)
        await rig.followNewWindows()
        rig.windows.vanish(finder.key)
        await rig.pull(finder)
        #expect(rig.desk.state.placed?.window == viewer)
        await rig.vanishPlaced(viewer)
        #expect(rig.desk.state.placed?.window == wechat)
    }
}
