target triple = "x86_64-pc-linux-gnu"

;; llvm::intresnsic
declare i64 @llvm.umax.i64(i64, i64)

define void @map_inplace(ptr %values, ptr %map, i64 %n) alwaysinline {
entry:
    br label %loop

loop:
    %i = phi i64 [ 0, %entry ], [ %i.0, %apply ]
    %more = icmp ult i64 %i, %n
    br i1 %more, label %apply, label %end

apply:
    %item_ptr = getelementptr inbounds ptr, ptr %values, i64 %i
    %item = load ptr, ptr %item_ptr
    call void %map(ptr %item)
    %i.0 = add i64 %i, 1
    br label %loop

end:
    ret void
}


define void @map_over_i8(ptr %values, ptr %map, i64 %n) alwaysinline {
entry:
    br label %loop

loop:
    %i = phi i64 [ 0, %entry ], [ %i.next, %apply ]
    %more = icmp ult i64 %i, %n
    br i1 %more, label %apply, label %end

apply:
    %item_ptr = getelementptr inbounds i8, ptr %values, i64 %i
    %item = load i8, ptr %item_ptr
    %mapped = call i8 %map(i8 %item)
    store i8 %mapped, ptr %item_ptr

    %i.next = add i64 %i, 1
    br label %loop

end:
    ret void
}

; provides map function with its indexand the elm
define void @imap_inplace(ptr %values, ptr %map, i64 %n) alwaysinline {
entry:
    br label %loop

loop:
    %i = phi i64 [ 0, %entry ], [ %i.0, %apply ]
    %more = icmp ult i64 %i, %n
    br i1 %more, label %apply, label %end

apply:
    %item_ptr = getelementptr inbounds ptr, ptr %values, i64 %i
    %item = load ptr, ptr %item_ptr
    call void %map(i64 %i, ptr %item)
    %i.0 = add i64 %i, 1
    br label %loop

end:
    ret void
}


define i64 @max(ptr %list, ptr %map, i64 %n) alwaysinline {
entry:
  br label %loop
  
loop:
  %i = phi i64 [ 0, %entry ], [ %i.1, %loop_body ]
  %maxi = phi i64 [ 0, %entry ], [ %maxi.1, %loop_body ]
  %more = icmp ult i64 %i, %n
  br i1 %more, label %loop_body, label %end 
  
loop_body:
  %item.ptr = getelementptr inbounds ptr, ptr %list, i64 %i
  %item = load ptr, ptr %item.ptr
  %mapped = call i64 %map(ptr %item)
  %maxi.1 = call i64 @llvm.umax.i64(i64 %mapped, i64 %maxi)
  %i.1 = add i64 %i, 1
  br label %loop

end:
  ret i64 %maxi
}
