import Vapor
import Fluent

struct NotifyController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let notify = routes.grouped("api", "notify")
        notify.post(use: sendNotify)
    }

    struct NotifyRequest: Content {
        let secret: String
        let title: String?
        let message: String
    }

    struct ChannelNotificationResult: Content {
        let channelInstanceId: UUID?
        let channelType: Int
        let success: Bool
        let message: String
    }
    struct NotifyResponse: Content {
        let success: Bool
        let message: String
        let results: [ChannelNotificationResult]?
    }

    func sendNotify(req: Request) async throws -> NotifyResponse {
        let notifyReq = try req.content.decode(NotifyRequest.self)
        // 查找任务
        guard let task = try await NotifyTaskModel.query(on: req.db)
            .filter(\.$secret == notifyReq.secret)
            .with(\.$channelInstances)
            .first() else {
            return NotifyResponse(success: false, message: "无效的secret或任务未激活", results: nil)
        }
        guard !task.channelInstances.isEmpty else {
            return NotifyResponse(success: false, message: "未关联任何通知渠道", results: nil)
        }
        var results: [ChannelNotificationResult] = []
        for instanceModel in task.channelInstances {
            let channel = Channel(rawValue: instanceModel.channelType)
            guard let channel = channel else {
                results.append(ChannelNotificationResult(
                    channelInstanceId: instanceModel.id,
                    channelType: instanceModel.channelType,
                    success: false,
                    message: "无效的渠道类型"
                ))
                continue
            }
            let instance = channel.instance(config: instanceModel.configString)
            do {
                try await instance.send(req: req, title: notifyReq.title ?? "通知", message: notifyReq.message)
                req.logger.info("通知发送成功: \(instanceModel.name)")
                results.append(ChannelNotificationResult(
                    channelInstanceId: instanceModel.id,
                    channelType: instanceModel.channelType,
                    success: true,
                    message: "消息已发送"
                ))
            } catch {
                req.logger.error("通知发送失败: \(instanceModel.name)，错误: \(error)")
                results.append(ChannelNotificationResult(
                    channelInstanceId: instanceModel.id,
                    channelType: instanceModel.channelType,
                    success: false,
                    message: "发送失败: \(error.localizedDescription)"
                ))
            }
        }
        let successCount = results.filter { $0.success }.count
        if successCount > 0 {
            return NotifyResponse(success: true, message: "发送成功，成功: \(successCount)，失败: \(results.count - successCount)", results: results)
        } else {
            return NotifyResponse(success: false, message: "全部发送失败", results: results)
        }
    }
} 
 