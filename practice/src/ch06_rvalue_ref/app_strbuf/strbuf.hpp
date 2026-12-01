// =============================================================================
// strbuf.hpp —— 一个"看得见移动语义"的动态数组缓冲区
//
// 为什么放在单独的头/源文件里：本示例的目的之一就是演示多文件目标的 CMake 写法
// （OBJECT 库 + target_link_libraries），所以故意把实现拆出去。
// =============================================================================
#pragma once

#include <cstddef>
#include <utility>

class StrBuf {
public:
    StrBuf() = default;
    explicit StrBuf(std::size_t capacity);

    // 拷贝：深拷贝，打日志便于观察"什么时候真的复制了"
    StrBuf(const StrBuf& other);
    StrBuf& operator=(const StrBuf& other);

    // 移动：偷指针 + 把对方置空，因此 noexcept 是必须的（否则 vector 扩容会退回拷贝）
    StrBuf(StrBuf&& other) noexcept;
    StrBuf& operator=(StrBuf&& other) noexcept;

    ~StrBuf();

    void push_back(char value);
    void append(const char* text);

    std::size_t size() const noexcept { return size_; }
    std::size_t capacity() const noexcept { return capacity_; }
    const char* data() const noexcept { return data_; }
    bool empty_buffer() const noexcept { return data_ == nullptr; }

    static int copy_count() noexcept { return copy_count_; }
    static int move_count() noexcept { return move_count_; }

private:
    void reserve(std::size_t needed);

    char* data_{nullptr};
    std::size_t size_{0};
    std::size_t capacity_{0};

    static int copy_count_;
    static int move_count_;
};

// 按值返回：C++17 起 guaranteed copy elision，这里不会调用任何构造函数
StrBuf make_filled(std::size_t count, char value);
