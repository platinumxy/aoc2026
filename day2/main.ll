target triple = "x86_64-pc-linux-gnu"

; libc 
declare i32 @printf(ptr, ...) nounwind
declare i64 @strlen(ptr) nounwind 

; shared::utils
declare void @panic(i32) noreturn 
; shared::fileio
declare ptr @load_file(ptr)
; shared::functional 
declare void @map_over_i8(ptr, ptr, i64) alwaysinline 
; shared::strops
declare i64 @bounded_char_count(ptr, i64, i8)


@input_filename = private unnamed_addr constant [10 x i8] c"input.txt\00"
@part_one_format = private unnamed_addr constant [13 x i8] c"task1: %lld\0A\00"
@part_two_format = private unnamed_addr constant [13 x i8] c"task2: %lld\0A\00"

@transitions = private constant [6 x [6 x i8]] [
    [6 x i8] [i8 6, i8 1, i8 2, i8 3, i8 4, i8 5],
    [6 x i8] [i8 5, i8 6, i8 1, i8 2, i8 3, i8 4],
    [6 x i8] [i8 4, i8 5, i8 6, i8 1, i8 2, i8 3],
    [6 x i8] [i8 3, i8 4, i8 5, i8 6, i8 1, i8 2],
    [6 x i8] [i8 2, i8 3, i8 4, i8 5, i8 6, i8 1],
    [6 x i8] [i8 1, i8 2, i8 3, i8 4, i8 5, i8 6]
]

define i32 @main() {
  %input = call ptr @load_file(ptr @input_filename)
  %n.0 = call i64 @strlen(ptr %input)
  call void @map_over_i8(ptr %input, ptr @colour_to_i8, i64 %n.0)


  %task1_result = call i64 @task1(ptr %input, i64 %n.0)
  call i32 (ptr, ...) @printf(ptr @part_one_format, i64 %task1_result)

  %task2_result = call i64 @task2(ptr %input, i64 %n.0)
  call i32 (ptr, ...) @printf(ptr @part_two_format, i64 %task2_result)

  ret i32 0 
}


define i64 @task1(ptr %input, i64 %n) { 
entry:
  br label %loop 

loop:
  %i = phi i64 [ 0, %entry ], [ %i.0, %body ]
  %moved = phi i64 [ 0, %entry ], [ %moved.0, %body ]
  %current = phi i64 [ 0, %entry ], [ %next.1, %body ]

  %cond = icmp ult i64 %i, %n
  br i1 %cond, label %body, label %return

body:
  %next.ptr = getelementptr i8, ptr %input, i64 %i
  %next.0 = load i8, ptr %next.ptr
  %next.1 = zext i8 %next.0 to i64

  %delta.ptr = getelementptr [6 x [6 x i8]], ptr @transitions,
                            i64 0, i64 %current, i64 %next.1
  %delta = load i8, ptr %delta.ptr

  %delta64 = zext i8 %delta to i64
  %moved.0 = add i64 %moved, %delta64
  %i.0 = add i64 %i, 1

  br label %loop
return:
  ret i64 %moved
}

define i64 @task2(ptr %input, i64 %n) {
entry:
  %r_cnt = call i64 @bounded_char_count(ptr %input, i64 %n, i8 0)
  %o_cnt = call i64 @bounded_char_count(ptr %input, i64 %n, i8 1)
  %y_cnt = call i64 @bounded_char_count(ptr %input, i64 %n, i8 2)
  %g_cnt = call i64 @bounded_char_count(ptr %input, i64 %n, i8 3)
  %b_cnt = call i64 @bounded_char_count(ptr %input, i64 %n, i8 4)
  %v_cnt = call i64 @bounded_char_count(ptr %input, i64 %n, i8 5)

  %counts = alloca [6 x i64]
  %r_ptr = getelementptr inbounds [6 x i64], ptr %counts, i64 0, i64 0
  %o_ptr = getelementptr inbounds [6 x i64], ptr %counts, i64 0, i64 1
  %y_ptr = getelementptr inbounds [6 x i64], ptr %counts, i64 0, i64 2
  %g_ptr = getelementptr inbounds [6 x i64], ptr %counts, i64 0, i64 3
  %b_ptr = getelementptr inbounds [6 x i64], ptr %counts, i64 0, i64 4
  %v_ptr = getelementptr inbounds [6 x i64], ptr %counts, i64 0, i64 5
  store i64 %r_cnt, ptr %r_ptr
  store i64 %o_cnt, ptr %o_ptr
  store i64 %y_cnt, ptr %y_ptr
  store i64 %g_cnt, ptr %g_ptr
  store i64 %b_cnt, ptr %b_ptr
  store i64 %v_cnt, ptr %v_ptr
  br label %loop

loop:
  %current = phi i8 [ 0, %entry ], [ %next, %body ]
  %total = phi i64 [ 0, %entry ], [ %total.0, %body ]

  %next = call i8 @tk2_next_best(ptr %counts, i8 %current)
  %done = icmp slt i8 %next, 0
  br i1 %done, label %return, label %body

body:
  %next.0 = zext i8 %next to i64
  %current.0 = zext i8 %current to i64

  %count_ptr = getelementptr inbounds [6 x i64], ptr %counts, i64 0, i64 %next.0
  %count = load i64, ptr %count_ptr
  %repeats = sub i64 %count, 1
  %repeat_moved = mul i64 %repeats, 6

  %delta_ptr = getelementptr inbounds [6 x [6 x i8]], ptr @transitions,
                            i64 0, i64 %current.0, i64 %next.0
  %delta = load i8, ptr %delta_ptr
  %delta64 = zext i8 %delta to i64

  %group_moved = add i64 %repeat_moved, %delta64
  %total.0 = add i64 %total, %group_moved
  store i64 0, ptr %count_ptr
  br label %loop

return:
  ret i64 %total
}


define i8 @tk2_next_best(ptr %counts, i8 %current) alwaysinline {
entry:
  %current.0 = zext i8 %current to i64
  br label %loop

loop:
  %i = phi i64 [ 0, %entry ], [ %i.0, %body ]
  %best = phi i64 [ -1, %entry ], [ %best.0, %body ]
  %best_distance = phi i64 [ 0, %entry ], [ %best_distance.0, %body ]

  %done = icmp uge i64 %i, 6
  br i1 %done, label %return, label %body

body:
  %count_ptr = getelementptr inbounds [6 x i64], ptr %counts, i64 0, i64 %i
  %count = load i64, ptr %count_ptr
  %available = icmp ugt i64 %count, 0

  %delta_ptr = getelementptr inbounds [6 x [6 x i8]], ptr @transitions,
                            i64 0, i64 %current.0, i64 %i
  %delta = load i8, ptr %delta_ptr
  %delta64 = zext i8 %delta to i64
  %further = icmp sgt i64 %delta64, %best_distance
  %take = and i1 %available, %further

  %best.0 = select i1 %take, i64 %i, i64 %best
  %best_distance.0 = select i1 %take, i64 %delta64, i64 %best_distance
  %i.0 = add i64 %i, 1
  br label %loop

return:
  %best.1 = trunc i64 %best to i8
  ret i8 %best.1
}


define i8 @colour_to_i8(i8 %colour_char) {
  switch i8 %colour_char, label %err [
      i8 114, label %r
      i8 111, label %o
      i8 121, label %y
      i8 103, label %g
      i8 98,  label %b
      i8 118, label %v
  ]
r:
  ret i8 0
o:
  ret i8 1
y:
  ret i8 2
g:
  ret i8 3
b:
  ret i8 4
v:
  ret i8 5
err:
  call void @panic(i32 10)
  unreachable 
}
