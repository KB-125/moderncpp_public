// 第6章 右值引用 —— 移动构造 / 移动赋值 / std::move
// std: c++11
#include <cstdio>
#include <cstring>
#include <utility>
#include <vector>

class Buffer {
public:
    explicit Buffer(std::size_t n) : size_(n), data_(new int[n]()) {
        std::printf("  [ctor ] size=%zu\n", size_);
    }

    ~Buffer() {
        std::printf("  [dtor ] size=%zu\n", size_);
        delete[] data_;
    }

    // 拷贝构造：真的分配 + 拷贝
    Buffer(const Buffer& other) : size_(other.size_), data_(new int[other.size_]) {
        std::memcpy(data_, other.data_, size_ * sizeof(int));
        std::printf("  [copy ] size=%zu\n", size_);
    }

    // 移动构造：只偷指针，O(1)
    Buffer(Buffer&& other) noexcept : size_(other.size_), data_(other.data_) {
        other.data_ = nullptr;
        other.size_ = 0;
        std::printf("  [move ] size=%zu\n", size_);
    }

    Buffer& operator=(const Buffer& other) {
        std::printf("  [copy=] size=%zu\n", other.size_);
        if (this != &other) {
            Buffer tmp(other);           // copy-and-swap
            std::swap(size_, tmp.size_);
            std::swap(data_, tmp.data_);
        }
        return *this;
    }

    Buffer& operator=(Buffer&& other) noexcept {
        std::printf("  [move=] size=%zu\n", other.size_);
        if (this != &other) {
            delete[] data_;
            size_ = other.size_;
            data_ = other.data_;
            other.data_ = nullptr;
            other.size_ = 0;
        }
        return *this;
    }

    std::size_t size() const { return size_; }
    int* data() const { return data_; }

private:
    std::size_t size_ = 0;
    int* data_ = nullptr;
};

Buffer make_buffer(std::size_t n) {
    return Buffer(n);                    // 返回纯右值，C++17 起保证不产生临时对象
}

int main() {
    std::printf("1) 直接构造\n");
    Buffer a(4);

    std::printf("2) 拷贝构造\n");
    Buffer b(a);

    std::printf("3) 移动构造（std::move 只是把左值转成右值引用）\n");
    Buffer c(std::move(b));

    std::printf("4) 移动赋值\n");
    a = std::move(c);

    std::printf("5) vector 扩容时走移动构造而不是拷贝\n");
    std::vector<Buffer> v;
    v.reserve(1);
    v.push_back(make_buffer(8));
    v.push_back(make_buffer(16));

    std::printf("a.size()=%zu, v.size()=%zu\n", a.size(), v.size());
    std::printf("程序结束，观察 dtor 顺序\n");
    return 0;
}
