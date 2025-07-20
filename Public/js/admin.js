// 管理面板公共JavaScript

// API基础URL
const API_BASE = '/api';

// 通用API调用函数
window.apiCall = async function(endpoint, options = {}) {
    const url = `${API_BASE}${endpoint}`;
    const defaultOptions = {
        headers: {
            'Content-Type': 'application/json',
        },
    };
    
    const finalOptions = { ...defaultOptions, ...options };
    
    try {
        const response = await fetch(url, finalOptions);
        
        if (!response.ok) {
            const error = await response.json();
            throw new Error(error.reason || `HTTP ${response.status}`);
        }
        
        // 处理204 No Content状态码
        if (response.status === 204) {
            return null;
        }
        
        return await response.json();
    } catch (error) {
        console.error(`API调用失败 (${endpoint}):`, error);
        throw error;
    }
}

// 显示消息提示
window.showMessage = function(message, type = 'info') {
    // 确保toast容器存在
    let toastContainer = document.querySelector('.toast-container');
    if (!toastContainer) {
        toastContainer = document.createElement('div');
        toastContainer.className = 'toast-container';
        document.body.appendChild(toastContainer);
    }
    
    // 创建toast元素
    const toast = document.createElement('div');
    toast.className = `toast ${type}`;
    
    toast.innerHTML = `
        <div class="toast-content">
            <div class="toast-title">${type.charAt(0).toUpperCase() + type.slice(1)}</div>
            <div class="toast-message">${message}</div>
        </div>
        <button class="toast-close" onclick="this.parentElement.remove()">×</button>
    `;
    
    // 添加到容器
    toastContainer.appendChild(toast);
    
    // 5秒后自动移除
    setTimeout(() => {
        if (toast.parentNode) {
            toast.classList.add('hiding');
            setTimeout(() => {
                if (toast.parentNode) {
                    toast.parentNode.removeChild(toast);
                }
            }, 300);
        }
    }, 5000);
}

// 确认对话框
window.confirmAction = function(message, callback) {
    if (confirm(message)) {
        callback();
    }
}

// 格式化日期
window.formatDate = function(dateString) {
    const date = new Date(dateString);
    return date.toLocaleString('zh-CN');
}

// 加载状态管理
window.showLoading = function(element, text = '加载中...') {
    if (typeof element === 'string') {
        element = document.getElementById(element);
    }
    
    if (element) {
        element.innerHTML = `<div class="loading">${text}</div>`;
    }
}

window.hideLoading = function(element) {
    if (typeof element === 'string') {
        element = document.getElementById(element);
    }
    
    if (element && element.querySelector('.loading')) {
        element.querySelector('.loading').remove();
    }
}

// 空状态显示
window.showEmptyState = function(element, title = '暂无数据', message = '') {
    // 支持传入 id 字符串或 dom 元素
    if (typeof element === 'string') {
        element = document.getElementById(element);
    }
    // 查找并行的空状态容器
    let emptyStateDiv = null;
    if (element && element.id && element.id.endsWith('TableBody')) {
        const emptyId = element.id.replace('TableBody', 'EmptyState');
        emptyStateDiv = document.getElementById(emptyId);
    }
    if (emptyStateDiv) {
        emptyStateDiv.style.display = '';
        emptyStateDiv.innerHTML = `
            <div class="empty-state">
                <h3>${title}</h3>
                ${message ? `<p>${message}</p>` : ''}
            </div>
        `;
        element.innerHTML = '';
    } else if (element) {
        // 兼容旧用法
        element.innerHTML = `
            <div class="empty-state">
                <h3>${title}</h3>
                ${message ? `<p>${message}</p>` : ''}
            </div>
        `;
    }
}

// 模态框管理
window.openModal = function(modalId) {
    const modal = document.getElementById(modalId);
    if (modal) {
        modal.style.display = 'block';
    }
}

window.closeModal = function(modalId) {
    const modal = document.getElementById(modalId);
    if (modal) {
        modal.style.display = 'none';
        // 重置表单
        const form = modal.querySelector('form');
        if (form) {
            form.reset();
        }
    }
}

// 点击模态框外部关闭
window.setupModalCloseOnOutsideClick = function() {
    window.onclick = function(event) {
        const modals = document.querySelectorAll('.modal');
        modals.forEach(modal => {
            if (event.target === modal) {
                modal.style.display = 'none';
            }
        });
    };
}

// 页面加载完成后的通用初始化
document.addEventListener('DOMContentLoaded', function() {
    // 设置模态框外部点击关闭
    setupModalCloseOnOutsideClick();
}); 