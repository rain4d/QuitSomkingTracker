import Foundation

/// 根据进步数据挑选一句克制的鼓励语。
enum Encouragement {

    static func message(avoided: Int, savedYuan: Double, streak: Int) -> String {
        if streak >= 7 {
            return "已连续达标 \(streak) 天，新的习惯正在形成，继续保持。"
        }
        if streak >= 3 {
            return "已连续达标 \(streak) 天，坚持得很棒。"
        }
        if savedYuan >= 100 {
            return "已省下 \(String(format: "%.0f", savedYuan)) 元，这笔钱可以做很多事。"
        }
        if avoided >= 100 {
            return "少抽 \(avoided) 支，肺部和钱包都轻松了不少。"
        }
        if avoided >= 20 {
            return "少抽 \(avoided) 支，是个很棒的开端。"
        }
        return "每少抽一支，都是实实在在的进步。今天也加油。"
    }
}
