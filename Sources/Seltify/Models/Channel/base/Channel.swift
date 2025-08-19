import Foundation
import Vapor

// 通知渠道实例协议
protocol ChannelInstance: Sendable {
    init(config: String)
    func send(req: Request, title: String, message: String) async throws
}

// 通知渠道枚举
enum Channel: Int, CaseIterable {
    case wecom = 1  
    case email = 2

    // 根据配置创建渠道实例
    func instance(config: String) -> any ChannelInstance {
        switch self {
        case .wecom:
            return WeComAppInstance(config: config)
        case .email:
            return EmailChannelInstance(config: config)
        }
    }

    // Config String的说明
    var configDescription: String {
        switch self {
        case .wecom:
            return "企业微信配置，格式为：{corp_id:xxx,agent_id:xxx,secret:xxx}"
        case .email:
            return "SMTP邮件配置，格式为：{hostname:xxx,port:xxx,username:xxx,password:xxx,to_email:xxx,from_name:xxx(可选)}"
        }
    }

    // 获取渠道名称
    var name: String {
        switch self {
        case .wecom:
            return "企业微信"
        case .email:
            return "电子邮件"
        }
    }

} 
