import Foundation
import Vapor

// 企业微信配置结构
struct WeComConfig: Codable {
    let corpId: String
    let agentId: String
    let secret: String
    let mediaId: String?
    
    enum CodingKeys: String, CodingKey {
        case corpId = "corp_id"
        case agentId = "agent_id"
        case secret
        case mediaId = "media_id"
    }
}

// 企业微信应用实例
struct WeComAppInstance: ChannelInstance {
    private let config: WeComConfig
    private let wecomService: WeComService
    
    init(config: String) {
        guard let data = config.data(using: .utf8),
              let wecomConfig = try? JSONDecoder().decode(WeComConfig.self, from: data) else {
            fatalError("无效的企业微信配置格式")
        }
        self.config = wecomConfig
        self.wecomService = WeComService(
            corpid: wecomConfig.corpId,
            corpsecret: wecomConfig.secret,
            agentid: wecomConfig.agentId
        )
    }
    
    func send(req: Request, title: String, message: String) async throws {
        if let mediaId = config.mediaId, !mediaId.isEmpty {
            let result = try await wecomService.sendMpnews(
                req: req,
                title: title,
                message: message,
                mediaId: mediaId
            )
            req.logger.info("企业微信图文消息发送成功: \(result)")
        } else {
            let result = try await wecomService.sendText(
                req: req,
                message
            )
            req.logger.info("企业微信消息发送成功: \(result)")
        }
    }
    
    // 发送 markdown 文本卡片
    func sendMarkdown(req: Request, title: String, message: String) async throws {
        do {
            let result = try await wecomService.sendMarkdownText(
                req: req,
                title: title,
                message: message
            )
            req.logger.info("企业微信 markdown 消息发送成功: \(result)")
        } catch {
            req.logger.error("企业微信 markdown 消息发送失败: \(error)")
            throw error
        }
    }
    
    // 发送图文消息
    func sendMpnews(req: Request, title: String, message: String, mediaId: String? = nil) async throws {
        let mediaIdToUse = mediaId ?? config.mediaId ?? ""
        do {
            let result = try await wecomService.sendMpnews(
                req: req,
                title: title,
                message: message,
                mediaId: mediaIdToUse
            )
            req.logger.info("企业微信图文消息发送成功: \(result)")
        } catch {
            req.logger.error("企业微信图文消息发送失败: \(error)")
            throw error
        }
    }
} 