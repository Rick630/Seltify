import Foundation
import Vapor

// 企业微信服务类
struct WeComService {
    private let corpid: String
    private let corpsecret: String
    private let agentid: String
    
    init(corpid: String, corpsecret: String, agentid: String) {
        self.corpid = corpid
        self.corpsecret = corpsecret
        self.agentid = agentid
    }
    
    // 获取 access_token
    private func getAccessToken(req: Request) async throws -> String {
        let url = "https://qyapi.weixin.qq.com/cgi-bin/gettoken"
        let response = try await req.client.get(URI(string: url), headers: [:], beforeSend: { clientReq in
            try clientReq.query.encode([
                "corpid": corpid,
                "corpsecret": corpsecret
            ])
        })
        let tokenResponse = try response.content.decode(WeComTokenResponse.self)
        if tokenResponse.errcode == 0 {
            return tokenResponse.access_token
        } else {
            throw WeComError.tokenError(tokenResponse.errmsg)
        }
    }
    
    // 发送文本消息
    func sendText(req: Request, _ message: String, touser: String = "@all") async throws -> String {
        let token = try await getAccessToken(req: req)
        let url = "https://qyapi.weixin.qq.com/cgi-bin/message/send?access_token=\(token)"
        let payload = WeComTextMessage(
            touser: touser,
            msgtype: "text",
            agentid: agentid,
            text: WeComTextContent(content: message),
            safe: "0"
        )
        return try await sendMessage(req: req, url: url, payload: payload)
    }
    
    // 发送 markdown 文本卡片
    func sendMarkdownText(req: Request, title: String, message: String, touser: String = "@all") async throws -> String {
        let token = try await getAccessToken(req: req)
        let url = "https://qyapi.weixin.qq.com/cgi-bin/message/send?access_token=\(token)"
        let html = message.replacingOccurrences(of: "\n", with: "<br/>")
        let payload = WeComTextCardMessage(
            touser: touser,
            msgtype: "textcard",
            agentid: agentid,
            textcard: WeComTextCard(
                title: title,
                description: html,
                url: "https://work.weixin.qq.com/"
            )
        )
        return try await sendMessage(req: req, url: url, payload: payload)
    }
    
    // 发送图文消息
    func sendMpnews(req: Request, title: String, message: String, mediaId: String, touser: String = "@all") async throws -> String {
        let token = try await getAccessToken(req: req)
        let url = "https://qyapi.weixin.qq.com/cgi-bin/message/send?access_token=\(token)"
        let article = WeComMpnewsArticle(
            title: title,
            thumb_media_id: mediaId,
            author: "Author",
            content_source_url: "",
            content: message.replacingOccurrences(of: "\n", with: "<br/>"),
            digest: message
        )
        let payload = WeComMpnewsMessage(
            touser: touser,
            msgtype: "mpnews",
            agentid: agentid,
            mpnews: WeComMpnews(articles: [article])
        )
        return try await sendMessage(req: req, url: url, payload: payload)
    }
    
    // 通用发送消息方法
    private func sendMessage<T: Content>(req: Request, url: String, payload: T) async throws -> String {
        let response = try await req.client.post(URI(string: url)) { clientReq in
            try clientReq.content.encode(payload)
        }
        let sendResponse = try response.content.decode(WeComSendResponse.self)
        if sendResponse.errcode == 0 {
            return sendResponse.errmsg
        } else {
            throw WeComError.sendError(sendResponse.errmsg)
        }
    }
}

// 响应结构体
struct WeComTokenResponse: Codable {
    let errcode: Int
    let errmsg: String
    let access_token: String
    let expires_in: Int
}

struct WeComSendResponse: Codable {
    let errcode: Int
    let errmsg: String
    let msgid: String?
}

// 消息结构体
struct WeComTextMessage: Content {
    let touser: String
    let msgtype: String
    let agentid: String
    let text: WeComTextContent
    let safe: String
}

struct WeComTextContent: Codable {
    let content: String
}

struct WeComTextCardMessage: Content {
    let touser: String
    let msgtype: String
    let agentid: String
    let textcard: WeComTextCard
}

struct WeComTextCard: Codable {
    let title: String
    let description: String
    let url: String
}

struct WeComMpnewsMessage: Content {
    let touser: String
    let msgtype: String
    let agentid: String
    let mpnews: WeComMpnews
}

struct WeComMpnews: Codable {
    let articles: [WeComMpnewsArticle]
}

struct WeComMpnewsArticle: Codable {
    let title: String
    let thumb_media_id: String
    let author: String
    let content_source_url: String
    let content: String
    let digest: String
}

// 错误类型
enum WeComError: Error {
    case tokenError(String)
    case sendError(String)
} 