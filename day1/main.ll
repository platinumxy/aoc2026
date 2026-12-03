target triple = "x86_64-pc-linux-gnu"

%indexed_value = type { i64, i64 }

; libc
declare void @free(ptr) nounwind
declare i32 @printf(ptr, ...) nounwind

; day1::parse
declare ptr @parse_input()

@part_one_format = private unnamed_addr constant [13 x i8] c"task1: %lld\0A\00"
@part_two_format = private unnamed_addr constant [13 x i8] c"task2: %lld\0A\00"

define i32 @main() {
    %sorted = call ptr @parse_input()
    %failed = icmp eq ptr %sorted, null
    br i1 %failed, label %err, label %tasks

tasks:
    %task1_result = call i64 @task1(ptr %sorted)
    call i32 (ptr, ...) @printf(ptr @part_one_format, i64 %task1_result)
    %task2_result = call i64 @task2(ptr %sorted)
    call i32 (ptr, ...) @printf(ptr @part_two_format, i64 %task2_result)
    call void @free(ptr %sorted)
    ret i32 0

err:
    ret i32 1
}

define i64 @task1(ptr %sorted) {
    %idx.0_ptr = getelementptr inbounds %indexed_value, ptr %sorted, i64 999, i32 1
    %idx.0 = load i64, ptr %idx.0_ptr
    %idx.1_ptr = getelementptr inbounds %indexed_value, ptr %sorted, i64 998, i32 1
    %idx.1 = load i64, ptr %idx.1_ptr
    %idx.2_ptr = getelementptr inbounds %indexed_value, ptr %sorted, i64 997, i32 1
    %idx.2 = load i64, ptr %idx.2_ptr
    %top_product.0 = mul i64 %idx.0, %idx.1
    %top_product.1 = mul i64 %top_product.0, %idx.2
    ret i64 %top_product.1
}

define i64 @task2(ptr %sorted) {
entry:
    br label %bottom_loop

bottom_loop:
    %i = phi i64 [ 0, %entry ], [ %i.0, %check_bottom ]
    %found = phi i64 [ 0, %entry ], [ %found.0, %check_bottom ]
    %product = phi i64 [ 1, %entry ], [ %product.0, %check_bottom ]
    %done = icmp eq i64 %found, 3
    br i1 %done, label %print_bottom, label %find_bottom

find_bottom:
    %in_range = icmp ult i64 %i, 1000
    br i1 %in_range, label %check_bottom, label %print_bottom

check_bottom:
    %value_ptr = getelementptr inbounds %indexed_value, ptr %sorted, i64 %i, i32 0
    %value = load i64, ptr %value_ptr
    %nonzero = icmp ne i64 %value, 0
    %idx_ptr = getelementptr inbounds %indexed_value, ptr %sorted, i64 %i, i32 1
    %idx = load i64, ptr %idx_ptr
    %factor = select i1 %nonzero, i64 %idx, i64 1
    %inc = zext i1 %nonzero to i64
    %found.0 = add i64 %found, %inc
    %product.0 = mul i64 %product, %factor
    %i.0 = add i64 %i, 1
    br label %bottom_loop

print_bottom:
    ret i64 %product
}