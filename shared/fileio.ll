target triple = "x86_64-pc-linux-gnu"

declare i32 @open(ptr, i32, ...) nounwind
declare i64 @lseek(i32, i64, i32) nounwind
declare i64 @read(i32, ptr, i64) nounwind
declare i32 @close(i32) nounwind
declare ptr @calloc(i64, i64) nounwind willreturn
declare void @free(ptr) nounwind

define i64 @file_size(i32 %fd) {
    %size = call i64 @lseek(i32 %fd, i64 0, i32 2)
    %failed = icmp slt i64 %size, 0
    br i1 %failed, label %err, label %rewind

rewind:
    %pos = call i64 @lseek(i32 %fd, i64 0, i32 0)
    %failed.0 = icmp slt i64 %pos, 0
    br i1 %failed.0, label %err, label %suc

suc:
    ret i64 %size

err:
    ret i64 -1
}

define ptr @load_file(ptr %path) {
    %fd = call i32 (ptr, i32, ...) @open(ptr %path, i32 0)
    %failed = icmp slt i32 %fd, 0
    br i1 %failed, label %open_err, label %get_size

get_size:
    %size = call i64 @file_size(i32 %fd)
    %failed.0 = icmp slt i64 %size, 0
    br i1 %failed.0, label %close_err, label %allocate

allocate:
    %buf_size = add i64 %size, 1
    %buf = call ptr @calloc(i64 1, i64 %buf_size)
    %failed.1 = icmp eq ptr %buf, null
    br i1 %failed.1, label %close_err, label %read_file

read_file:
    %n_read = call i64 @read(i32 %fd, ptr %buf, i64 %size)
    %failed.2 = icmp ne i64 %n_read, %size
    br i1 %failed.2, label %read_err, label %suc

suc:
    call i32 @close(i32 %fd)
    ret ptr %buf

read_err:
    call i32 @close(i32 %fd)
    call void @free(ptr %buf)
    ret ptr null

close_err:
    call i32 @close(i32 %fd)
    ret ptr null

open_err:
    ret ptr null
}
