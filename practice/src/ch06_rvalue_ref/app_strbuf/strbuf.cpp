#include "strbuf.hpp"

#include <algorithm>
#include <cstring>

int StrBuf::copy_count_ = 0;
int StrBuf::move_count_ = 0;

StrBuf::StrBuf(std::size_t capacity) {
    if (capacity > 0) {
        data_ = new char[capacity];
        capacity_ = capacity;
    }
}

StrBuf::StrBuf(const StrBuf& other) : size_(other.size_), capacity_(other.capacity_) {
    ++copy_count_;
    if (other.data_ != nullptr) {
        data_ = new char[capacity_];
        std::memcpy(data_, other.data_, size_);
    }
}

StrBuf& StrBuf::operator=(const StrBuf& other) {
    if (this == &other) return *this;
    ++copy_count_;
    StrBuf tmp(other);          // copy-and-swap：异常安全
    std::swap(data_, tmp.data_);
    std::swap(size_, tmp.size_);
    std::swap(capacity_, tmp.capacity_);
    return *this;
}

StrBuf::StrBuf(StrBuf&& other) noexcept
    : data_(other.data_), size_(other.size_), capacity_(other.capacity_) {
    ++move_count_;
    other.data_ = nullptr;      // 关键：被移动对象变成"空壳"，析构时不会重复 delete
    other.size_ = 0;
    other.capacity_ = 0;
}

StrBuf& StrBuf::operator=(StrBuf&& other) noexcept {
    if (this == &other) return *this;
    ++move_count_;
    delete[] data_;
    data_ = other.data_;
    size_ = other.size_;
    capacity_ = other.capacity_;
    other.data_ = nullptr;
    other.size_ = 0;
    other.capacity_ = 0;
    return *this;
}

StrBuf::~StrBuf() { delete[] data_; }

void StrBuf::reserve(std::size_t needed) {
    if (needed <= capacity_) return;
    std::size_t next = capacity_ == 0 ? 8 : capacity_ * 2;
    while (next < needed) next *= 2;
    char* fresh = new char[next];
    if (data_ != nullptr) {
        std::memcpy(fresh, data_, size_);
        delete[] data_;
    }
    data_ = fresh;
    capacity_ = next;
}

void StrBuf::push_back(char value) {
    reserve(size_ + 1);
    data_[size_++] = value;
}

void StrBuf::append(const char* text) {
    if (text == nullptr) return;
    const std::size_t length = std::strlen(text);
    reserve(size_ + length);
    std::memcpy(data_ + size_, text, length);
    size_ += length;
}

StrBuf make_filled(std::size_t count, char value) {
    StrBuf buffer;
    for (std::size_t i = 0; i < count; ++i) buffer.push_back(value);
    return buffer;   // NRVO / guaranteed elision：没有移动也没有拷贝
}
