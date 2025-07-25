import Fluent
import Vapor

// 分页响应结构
struct PaginatedResponse<T: Content>: Content {
    let items: [T]
    let page: Int
    let pageSize: Int
    let total: Int
    let totalPages: Int
}

