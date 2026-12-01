// 第33章 协程 —— 手写一个 Generator<int>
// std: c++20
// expect: 0 1 4 9 16
//（ctest 断言：运行输出里必须出现上一行的文本）
#include <coroutine>
#include <cstdio>
#include <exception>
#include <utility>

template <class T>
class Generator {
public:
    struct promise_type {
        T value{};

        std::suspend_always initial_suspend() noexcept { return {}; }
        std::suspend_always final_suspend() noexcept { return {}; }
        std::suspend_always yield_value(T v) {
            value = v;
            return {};
        }
        void return_void() {}
        void unhandled_exception() { std::terminate(); }

        Generator get_return_object() {
            return Generator{std::coroutine_handle<promise_type>::from_promise(*this)};
        }
    };

    explicit Generator(std::coroutine_handle<promise_type> h) : handle_(h) {}
    Generator(Generator&& other) noexcept : handle_(other.handle_) { other.handle_ = nullptr; }
    Generator(const Generator&) = delete;
    Generator& operator=(const Generator&) = delete;

    ~Generator() {
        if (handle_) {
            handle_.destroy();
        }
    }

    // 恢复执行，返回是否还有值
    bool next() {
        if (!handle_ || handle_.done()) {
            return false;
        }
        handle_.resume();
        return !handle_.done();
    }

    T value() const { return handle_.promise().value; }

private:
    std::coroutine_handle<promise_type> handle_;
};

Generator<int> squares(int n) {
    for (int i = 0; i < n; ++i) {
        co_yield i * i;                  // 挂起点：把控制权交回调用者
    }
}

int main() {
    std::printf("squares(5): ");
    auto gen = squares(5);
    while (gen.next()) {
        std::printf("%d ", gen.value());
    }
    std::printf("\n");

    // 惰性求值：生成器只有在 next() 被调用时才推进
    std::printf("只取前 2 个: ");
    auto lazy = squares(1000);
    for (int i = 0; i < 2 && lazy.next(); ++i) {
        std::printf("%d ", lazy.value());
    }
    std::printf("\n");
    return 0;
}
