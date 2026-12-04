target triple = "x86_64-pc-linux-gnu"

; libc
declare void @free(ptr) nounwind
declare i32 @printf(ptr, ...) nounwind

; shared::fileio
declare ptr @load_file(ptr)  

; shared::strops
%Grid = type { ptr, i64, i64 }
declare %Grid @parse_grid(ptr)

; shared::functional
declare void @map_over_i8(ptr, ptr, i64) alwaysinline

; llvm
declare i64 @llvm.minnum.i64(i64 %Val0, i64 %Val1)



@input_filename = private unnamed_addr constant [10 x i8] c"input.txt\00"
@part_one_format = private unnamed_addr constant [13 x i8] c"task1: %lld\0A\00"
@part_two_format = private unnamed_addr constant [13 x i8] c"task2: %lld\0A\00"

define i32 @main() {
entry:
  %input = call ptr @load_file(ptr @input_filename)
  %grid = call %Grid @parse_grid(ptr %input)

  %tbl = extractvalue %Grid %grid, 0
  %x = extractvalue %Grid %grid, 1
  %y = extractvalue %Grid %grid, 2
  %total = mul i64 %x, %y
  call void @map_over_i8(ptr %tbl, ptr @is_hash, i64 %total)
  
  %task1_result = call i64 @task1(%Grid %grid)
  call i32 (ptr, ...) @printf(ptr @part_one_format, i64 %task1_result)
  
  %task2_result = call i64 @task2(%Grid %grid)
  call i32 (ptr, ...) @printf(ptr @part_two_format, i64 %task2_result)

  ret i32 0
}

define i8 @is_hash(i8 %val) alwaysinline {
  %comp.0 = icmp eq i8 %val, 35 
  %comp.1 = zext i1 %comp.0 to i8
  ret i8 %comp.1
}


define i64 @task1(%Grid %grid) {
entry:
  %tbl = extractvalue %Grid %grid, 0
  %x   = extractvalue %Grid %grid, 1
  br label %loop.i

  ; for (i = 1; i < x; i++)
loop.i:
  %sum.i = phi i64 [ 0, %entry ], [ %sum.j, %loop_prolog.i ]
  %i     = phi i64 [ 1, %entry ], [ %i.1,   %loop_prolog.i ]
  %comp.i = icmp ult i64 %i, %x
  br i1 %comp.i, label %loop_body.i, label %end

loop_body.i:
  %ilimit = sub i64 %x, %i       ; j + i < x, k + i < x
  br label %loop.j

  ; for (j = 0; j < x - i; j++)
loop.j:
  %sum.j = phi i64 [ %sum.i, %loop_body.i ], [ %sum.k, %loop_prolog.j ]
  %j     = phi i64 [ 0,      %loop_body.i ], [ %j.1,   %loop_prolog.j ]
  %comp.j = icmp ult i64 %j, %ilimit
  br i1 %comp.j, label %loop_body.j, label %loop_prolog.i

loop_body.j:
  br label %loop.k

  ; for (k = 0; k < x - i; k++)
loop.k:
  %sum.k = phi i64 [ %sum.j, %loop_body.j ], [ %sum.new, %loop_prolog.k ]
  %k     = phi i64 [ 0,      %loop_body.j ], [ %k.1,     %loop_prolog.k ]
  %comp.k = icmp ult i64 %k, %ilimit
  br i1 %comp.k, label %loop_body.k, label %loop_prolog.j

loop_body.k:
  ; corners: grid[j][k] grid[j+i][k] grid[j][k+i] grid[j+i][k+i]
  %j_delta = add i64 %j, %i
  %k_delta = add i64 %k, %i

  %row.j  = mul i64 %j,       %x
  %row.jd = mul i64 %j_delta, %x

  %idx.1 = add i64 %row.j,  %k
  %idx.2 = add i64 %row.jd, %k
  %idx.3 = add i64 %row.j,  %k_delta
  %idx.4 = add i64 %row.jd, %k_delta

  %ptr.1 = getelementptr i8, ptr %tbl, i64 %idx.1
  %ptr.2 = getelementptr i8, ptr %tbl, i64 %idx.2
  %ptr.3 = getelementptr i8, ptr %tbl, i64 %idx.3
  %ptr.4 = getelementptr i8, ptr %tbl, i64 %idx.4

  %val.1 = load i8, ptr %ptr.1
  %val.2 = load i8, ptr %ptr.2
  %val.3 = load i8, ptr %ptr.3
  %val.4 = load i8, ptr %ptr.4

  %and.0 = and i8 %val.1, %val.2
  %and.1 = and i8 %val.3, %val.4
  %and.2 = and i8 %and.0, %and.1
  %is.square = icmp eq i8 %and.2, 1

  %equiv   = zext i1 %is.square to i64
  %sum.new = add i64 %sum.k, %equiv
  br label %loop_prolog.k

loop_prolog.k:
  %k.1 = add i64 %k, 1
  br label %loop.k

loop_prolog.j:
  %j.1 = add i64 %j, 1
  br label %loop.j

loop_prolog.i:
  %i.1 = add i64 %i, 1
  br label %loop.i

end:
  ret i64 %sum.i
}

%Cord = type { i64, i64} 

define i64 @task2(%Grid %grid) {
entry:
  %tbl = extractvalue %Grid %grid, 0
  %rows = extractvalue %Grid %grid, 1
  %cols = extractvalue %Grid %grid, 2
  %total = mul i64 %rows, %cols
  %points = alloca %Cord, i64 %total
  br label %collect

; collect every tree cell into points[]
collect:
  %idx = phi i64 [ 0, %entry ], [ %idx.next, %collect.next ]
  %n = phi i64 [ 0, %entry ], [ %n.next, %collect.next ]
  %more = icmp ult i64 %idx, %total
  br i1 %more, label %collect.body, label %pairs.init

collect.body:
  %cell.ptr = getelementptr i8, ptr %tbl, i64 %idx
  %cell = load i8, ptr %cell.ptr
  %is.tree = icmp eq i8 %cell, 1
  br i1 %is.tree, label %store.point, label %collect.next

store.point:
  %row = udiv i64 %idx, %cols
  %col = urem i64 %idx, %cols
  %point.ptr = getelementptr %Cord, ptr %points, i64 %n
  %point.0 = insertvalue %Cord poison, i64 %row, 0
  %point = insertvalue %Cord %point.0, i64 %col, 1
  store %Cord %point, ptr %point.ptr
  %n.stored = add i64 %n, 1
  br label %collect.next

collect.next:
  %n.next = phi i64 [ %n, %collect.body ], [ %n.stored, %store.point ]
  %idx.next = add i64 %idx, 1
  br label %collect

pairs.init:
  br label %loop.i

; for (i = 0; i < n; i++)
loop.i:
  %sum.i = phi i64 [ 0, %pairs.init ], [ %sum.j, %loop_prolog.i ]
  %i = phi i64 [ 0, %pairs.init ], [ %i.next, %loop_prolog.i ]
  %cond.i = icmp ult i64 %i, %n
  br i1 %cond.i, label %loop.body.i, label %done

loop.body.i:
  %j.start = add i64 %i, 1
  br label %loop.j

; for (j = i + 1; j < n; j++)
loop.j:
  %sum.j = phi i64 [ %sum.i, %loop.body.i ], [ %sum.k, %loop_prolog.j ]
  %j = phi i64 [ %j.start, %loop.body.i ], [ %j.next, %loop_prolog.j ]
  %cond.j = icmp ult i64 %j, %n
  br i1 %cond.j, label %loop.body.j, label %loop_prolog.i

loop.body.j:
  %a.ptr = getelementptr %Cord, ptr %points, i64 %i
  %a = load %Cord, ptr %a.ptr
  %b.ptr = getelementptr %Cord, ptr %points, i64 %j
  %b = load %Cord, ptr %b.ptr

  ; square on one side of AB
  %pair.1 = call { %Cord, %Cord } @calc_pair(%Cord %a, %Cord %b)
  %c = extractvalue { %Cord, %Cord } %pair.1, 0
  %d = extractvalue { %Cord, %Cord } %pair.1, 1
  %c.ok = call i1 @is_tree(%Cord %c, ptr %tbl, i64 %rows, i64 %cols)
  %d.ok = call i1 @is_tree(%Cord %d, ptr %tbl, i64 %rows, i64 %cols)
  %hit.1 = and i1 %c.ok, %d.ok
  %hit.1.i = zext i1 %hit.1 to i64

  ; square on the other side of AB
  %pair.2 = call { %Cord, %Cord } @calc_pair(%Cord %b, %Cord %a)
  %e = extractvalue { %Cord, %Cord } %pair.2, 0
  %f = extractvalue { %Cord, %Cord } %pair.2, 1
  %e.ok = call i1 @is_tree(%Cord %e, ptr %tbl, i64 %rows, i64 %cols)
  %f.ok = call i1 @is_tree(%Cord %f, ptr %tbl, i64 %rows, i64 %cols)
  %hit.2 = and i1 %e.ok, %f.ok
  %hit.2.i = zext i1 %hit.2 to i64

  %hits = add i64 %hit.1.i, %hit.2.i
  %sum.k = add i64 %sum.j, %hits
  br label %loop_prolog.j

loop_prolog.j:
  %j.next = add i64 %j, 1
  br label %loop.j

loop_prolog.i:
  %i.next = add i64 %i, 1
  br label %loop.i

done:
  %result = lshr i64 %sum.i, 2 ; drop the extra 4 sides 
  ret i64 %result
}

define i1 @is_tree(%Cord %p, ptr %tbl, i64 %rows, i64 %cols) alwaysinline {
entry:
  %r = extractvalue %Cord %p, 0
  %c = extractvalue %Cord %p, 1

  ; reject neg cords 
  %r.ok = icmp ult i64 %r, %rows
  %c.ok = icmp ult i64 %c, %cols
  %in.bounds = and i1 %r.ok, %c.ok
  br i1 %in.bounds, label %lookup, label %not.tree

lookup:
  %row.off = mul i64 %r, %cols
  %idx = add i64 %row.off, %c
  %ptr = getelementptr i8, ptr %tbl, i64 %idx
  %val = load i8, ptr %ptr
  %tree = icmp eq i8 %val, 1
  ret i1 %tree

not.tree:
  ret i1 false
}


define { %Cord, %Cord } @calc_pair(%Cord %a, %Cord %b) alwaysinline {
  %a.x = extractvalue %Cord %a, 0 
  %a.y = extractvalue %Cord %a, 1 
  %b.x = extractvalue %Cord %b, 0 
  %b.y = extractvalue %Cord %b, 1 

  %dx = sub i64 %a.x, %b.x
  %dy = sub i64 %a.y, %b.y 

  %c.x = sub i64 %a.x, %dy
  %c.y = add i64 %a.y, %dx
  %d.x = sub i64 %b.x, %dy
  %d.y = add i64 %b.y, %dx

  %c0 = insertvalue %Cord poison, i64 %c.x, 0
  %c  = insertvalue %Cord %c0, i64 %c.y, 1
  %d0 = insertvalue %Cord poison, i64 %d.x, 0
  %d  = insertvalue %Cord %d0, i64 %d.y, 1

  %r0 = insertvalue { %Cord, %Cord } poison, %Cord %c, 0
  %r1 = insertvalue { %Cord, %Cord } %r0, %Cord %d, 1
  ret { %Cord, %Cord } %r1
}
