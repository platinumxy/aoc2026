target triple = "x86_64-pc-linux-gnu"

; libc
declare void @qsort(ptr, i64, i64, ptr) nounwind willreturn
declare noalias ptr @calloc(i64, i64) allocsize(0, 1) nounwind willreturn
declare void @free(ptr nocapture) nounwind willreturn

; llvm::intrinsics
declare void @llvm.memmove.p0.p0.i64(ptr nocapture writeonly, ptr nocapture readonly, i64, i1 immarg)

@default_set_size = private unnamed_addr constant i64 32

; not a greattt set each insertion is likely to be quite fast as the list is nearly sorted

; elm_size, cmp_func, capacity, ptr, used
%Set = type { i64, ptr, i64, ptr, i64 }

define noalias %Set* @set_new(i64 %elm_size, ptr %cmp_func) nounwind willreturn {
    %set_size.ptr = getelementptr %Set, ptr null, i32 1
    %set_size = ptrtoint ptr %set_size.ptr to i64
    %set = call ptr @calloc(i64 1, i64 %set_size)

    %capacity = load i64, ptr @default_set_size
    %buffer = call ptr @calloc(i64 %capacity, i64 %elm_size)

    %elm_size.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 0
    %cmp_func.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 1
    %capacity.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 2
    %buffer.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 3
    %used.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 4

    store i64 %elm_size, ptr %elm_size.ptr
    store ptr %cmp_func, ptr %cmp_func.ptr
    store i64 %capacity, ptr %capacity.ptr
    store ptr %buffer, ptr %buffer.ptr
    store i64 0, ptr %used.ptr
    ret ptr %set
}

define void @set_cmp_func(%Set* nocapture %set, ptr %cmp_func) nounwind willreturn {
    %cmp_func.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 1
    store ptr %cmp_func, ptr %cmp_func.ptr
    ret void
}

define void @set_free(%Set* nocapture %set) nounwind willreturn {
    %buffer.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 3
    %buffer = load ptr, ptr %buffer.ptr
    call void @free(ptr %buffer)
    call void @free(ptr %set)
    ret void
}

define void @set_insert(%Set* nocapture %set, ptr nocapture %element) {
entry:
    %elm_size.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 0
    %cmp_func.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 1
    %capacity.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 2
    %buffer.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 3
    %used.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 4

    %elm_size = load i64, ptr %elm_size.ptr
    %cmp_func = load ptr, ptr %cmp_func.ptr
    %used = load i64, ptr %used.ptr
    br label %search

search:
    %low = phi i64 [ 0, %entry ], [ %low.next, %move_right ], [ %low, %move_left ]
    %high = phi i64 [ %used, %entry ], [ %high, %move_right ], [ %mid, %move_left ]
    %not_done = icmp ult i64 %low, %high
    br i1 %not_done, label %compare_item, label %check_capacity

compare_item:
    %distance = sub i64 %high, %low
    %half = lshr i64 %distance, 1
    %mid = add i64 %low, %half
    %offset = mul i64 %mid, %elm_size
    %search.buffer = load ptr, ptr %buffer.ptr
    %mid_ptr = getelementptr inbounds i8, ptr %search.buffer, i64 %offset
    %cmp_result = call i32 %cmp_func(ptr %mid_ptr, ptr %element)
    %is_equal = icmp eq i32 %cmp_result, 0
    br i1 %is_equal, label %already_present, label %compare

compare:
    %is_less = icmp slt i32 %cmp_result, 0
    br i1 %is_less, label %move_right, label %move_left

move_right:
    %low.next = add i64 %mid, 1
    br label %search

move_left:
    br label %search

already_present:
    ret void

check_capacity:
    %capacity = load i64, ptr %capacity.ptr
    %is_full = icmp eq i64 %used, %capacity
    br i1 %is_full, label %set_expand, label %insert
set_expand:
    call void @set_expand(ptr %set)
    br label %insert
insert:
    %insert.buffer = load ptr, ptr %buffer.ptr
    %insert_offset = mul i64 %low, %elm_size
    %insert_ptr = getelementptr inbounds i8, ptr %insert.buffer, i64 %insert_offset
    %next_offset = add i64 %insert_offset, %elm_size
    %next_ptr = getelementptr inbounds i8, ptr %insert.buffer, i64 %next_offset
    %tail_count = sub i64 %used, %low
    %tail_size = mul i64 %tail_count, %elm_size
    call void @llvm.memmove.p0.p0.i64(ptr %next_ptr, ptr %insert_ptr, i64 %tail_size, i1 false)
    call void @llvm.memmove.p0.p0.i64(ptr %insert_ptr, ptr %element, i64 %elm_size, i1 false)
    %used.new = add i64 %used, 1
    store i64 %used.new, ptr %used.ptr
    ret void
}

define i1 @set_pop(%Set* nocapture %set, ptr nocapture %element) {
    %elm_size.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 0
    %buffer.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 3
    %used.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 4

    %elm_size = load i64, ptr %elm_size.ptr
    %used = load i64, ptr %used.ptr
    %is_empty = icmp eq i64 %used, 0
    br i1 %is_empty, label %empty, label %pop

pop:
    %new_used = sub i64 %used, 1
    store i64 %new_used, ptr %used.ptr
    %buffer = load ptr, ptr %buffer.ptr
    %offset = mul i64 %new_used, %elm_size
    %pop_ptr = getelementptr inbounds i8, ptr %buffer, i64 %offset
    call void @llvm.memmove.p0.p0.i64(ptr %element, ptr %pop_ptr, i64 %elm_size, i1 false)
    ret i1 true
empty:
    ret i1 false
}

define i64 @set_sum(%Set* nocapture %set) {
entry:
    %elm_size.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 0
    %buffer.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 3
    %used.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 4

    %elm_size = load i64, ptr %elm_size.ptr
    %buffer = load ptr, ptr %buffer.ptr
    %used = load i64, ptr %used.ptr
    %is_i8 = icmp eq i64 %elm_size, 1
    br i1 %is_i8, label %sum_i8.loop, label %check_i64

check_i64:
    %is_i64 = icmp eq i64 %elm_size, 8
    br i1 %is_i64, label %sum_i64.loop, label %invalid_size

sum_i8.loop:
    %i8.index = phi i64 [ 0, %entry ], [ %i8.index.next, %sum_i8.body ]
    %i8.sum = phi i64 [ 0, %entry ], [ %i8.sum.next, %sum_i8.body ]
    %i8.has_more = icmp ult i64 %i8.index, %used
    br i1 %i8.has_more, label %sum_i8.body, label %sum_i8.done

sum_i8.body:
    %i8.ptr = getelementptr inbounds i8, ptr %buffer, i64 %i8.index
    %i8.value = load i8, ptr %i8.ptr
    %i8.value.extended = sext i8 %i8.value to i64
    %i8.sum.next = add i64 %i8.sum, %i8.value.extended
    %i8.index.next = add i64 %i8.index, 1
    br label %sum_i8.loop

sum_i8.done:
    ret i64 %i8.sum

sum_i64.loop:
    %i64.index = phi i64 [ 0, %check_i64 ], [ %i64.index.next, %sum_i64.body ]
    %i64.sum = phi i64 [ 0, %check_i64 ], [ %i64.sum.next, %sum_i64.body ]
    %i64.has_more = icmp ult i64 %i64.index, %used
    br i1 %i64.has_more, label %sum_i64.body, label %sum_i64.done

sum_i64.body:
    %i64.offset = mul i64 %i64.index, 8
    %i64.ptr = getelementptr inbounds i8, ptr %buffer, i64 %i64.offset
    %i64.value = load i64, ptr %i64.ptr
    %i64.sum.next = add i64 %i64.sum, %i64.value
    %i64.index.next = add i64 %i64.index, 1
    br label %sum_i64.loop

sum_i64.done:
    ret i64 %i64.sum

invalid_size:
    unreachable
}

define i1 @set_contains(%Set* nocapture %set, ptr nocapture %element) {
 entry:
    %elm_size.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 0
    %cmp_func.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 1
    %buffer.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 3
    %used.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 4

    %elm_size = load i64, ptr %elm_size.ptr
    %cmp_func = load ptr, ptr %cmp_func.ptr
    %buffer = load ptr, ptr %buffer.ptr
    %used = load i64, ptr %used.ptr

    br label %loop

loop:
    %low = phi i64 [ 0, %entry ], [ %low.next, %move_right ], [ %low, %compare ]
    %high = phi i64 [ %used, %entry ], [ %high, %move_right ], [ %mid, %compare ]
    %not_done = icmp ult i64 %low, %high
    br i1 %not_done, label %search, label %not_found

search:
    %distance = sub i64 %high, %low
    %half = lshr i64 %distance, 1
    %mid = add i64 %low, %half
    %offset = mul i64 %mid, %elm_size
    %mid_ptr = getelementptr inbounds i8, ptr %buffer, i64 %offset
    %cmp_result = call i32 %cmp_func(ptr %mid_ptr, ptr %element)
    %is_equal = icmp eq i32 %cmp_result, 0
    br i1 %is_equal, label %found, label %compare

compare:
    %is_less = icmp slt i32 %cmp_result, 0
    br i1 %is_less, label %move_right, label %loop

move_right:
    %low.next = add i64 %mid, 1
    br label %loop

found:
    ret i1 true
not_found:
    ret i1 false
}

define void @set_expand(%Set* nocapture %set) nounwind {
    %elm_size.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 0
    %capacity.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 2
    %buffer.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 3
    %used.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 4

    %elm_size = load i64, ptr %elm_size.ptr
    %capacity = load i64, ptr %capacity.ptr
    %buffer = load ptr, ptr %buffer.ptr
    %used = load i64, ptr %used.ptr

    %capacity.f = uitofp i64 %capacity to double
    %new_capacity.f = fmul double %capacity.f, 1.500000e+00
    %new_capacity = fptoui double %new_capacity.f to i64

    %new_buffer = call ptr @calloc(i64 %new_capacity, i64 %elm_size)
    %copy_size = mul i64 %used, %elm_size
    call void @llvm.memmove.p0.p0.i64(ptr %new_buffer, ptr %buffer, i64 %copy_size, i1 false)
    call void @free(ptr %buffer)
    store ptr %new_buffer, ptr %buffer.ptr
    store i64 %new_capacity, ptr %capacity.ptr
    ret void
}

define void @set_dedupe(%Set* nocapture %set) {
    %cmp.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 1
    %buffer.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 3
    %used.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 4
    %elm_size.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 0

    %cmp = load ptr, ptr %cmp.ptr
    %buffer = load ptr, ptr %buffer.ptr
    %used = load i64, ptr %used.ptr
    %elm_size = load i64, ptr %elm_size.ptr

    %empty = icmp eq i64 %used, 0
    br i1 %empty, label %done, label %sort

sort:
    call void @set_sort(ptr %set)
    br label %loop

loop:
    %i = phi i64 [ 1, %sort ], [ %i.skip, %skip ], [ %i.keep, %keep ]
    %chase = phi i64 [ 0, %sort ], [ %chase, %skip ], [ %chase.next, %keep ]
    %cond = icmp ult i64 %i, %used
    br i1 %cond, label %loop_body, label %end

loop_body:
    %prev_offset = mul i64 %chase, %elm_size
    %curr_offset = mul i64 %i, %elm_size
    %prev_ptr = getelementptr inbounds i8, ptr %buffer, i64 %prev_offset
    %curr_ptr = getelementptr inbounds i8, ptr %buffer, i64 %curr_offset
    %cmp_result = call i32 %cmp(ptr %prev_ptr, ptr %curr_ptr)
    %is_equal = icmp eq i32 %cmp_result, 0
    br i1 %is_equal, label %skip, label %keep

skip:
    %i.skip = add i64 %i, 1
    br label %loop

keep:
    %chase.next = add i64 %chase, 1
    %chase_offset = mul i64 %chase.next, %elm_size
    %chase_ptr = getelementptr inbounds i8, ptr %buffer, i64 %chase_offset
    call void @llvm.memmove.p0.p0.i64(ptr %chase_ptr, ptr %curr_ptr, i64 %elm_size, i1 false)
    %i.keep = add i64 %i, 1
    br label %loop

end:
    %used.new = add i64 %chase, 1
    store i64 %used.new, ptr %used.ptr
    br label %done

done:
    ret void
}

define void @set_sort(%Set* nocapture %set) {
    %cmp.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 1
    %buffer.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 3
    %used.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 4
    %elm_size.ptr = getelementptr inbounds %Set, ptr %set, i32 0, i32 0

    %cmp = load ptr, ptr %cmp.ptr
    %buffer = load ptr, ptr %buffer.ptr
    %used = load i64, ptr %used.ptr
    %elm_size = load i64, ptr %elm_size.ptr

    call void @qsort(ptr %buffer, i64 %used, i64 %elm_size, ptr %cmp)
    ret void
}


define i32 @default_cmp_i8(ptr %lhs.ptr, ptr %rhs.ptr) {
    %lhs = load i8, ptr %lhs.ptr
    %rhs = load i8, ptr %rhs.ptr
    %is_less = icmp slt i8 %lhs, %rhs
    %is_greater = icmp sgt i8 %lhs, %rhs
    %less_result = select i1 %is_less, i32 -1, i32 0
    %result = select i1 %is_greater, i32 1, i32 %less_result
    ret i32 %result
}

define i32 @default_cmp_i64(ptr %lhs.ptr, ptr %rhs.ptr) {
    %lhs = load i64, ptr %lhs.ptr
    %rhs = load i64, ptr %rhs.ptr
    %is_less = icmp slt i64 %lhs, %rhs
    %is_greater = icmp sgt i64 %lhs, %rhs
    %less_result = select i1 %is_less, i32 -1, i32 0
    %result = select i1 %is_greater, i32 1, i32 %less_result
    ret i32 %result
}