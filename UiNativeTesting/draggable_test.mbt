///|
fn drag_page(
  x : @UiNative.DragAxis,
  graph : @Reactive.Graph,
  seen : Array[String],
) -> (
  @UiNativeTesting.MockNativeHost,
  @UiNativeReconciler.MountedNativeRoot[Int32, Unit, Unit],
) {
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "DragTest",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _m) { ctx.set(()) },
    view=fn(_ctx, _m) {
      @UiNative.vstack([
        @UiNative.box(class="w-20 h-20", testid="puck", [])
        |> @UiNative.draggable(
          x~,
          key_step=10.0,
          on_grab=fn(_) { seen.push("grab") },
          on_drop=fn(_) { seen.push("drop") },
          on_settle=fn() { seen.push("rest") },
        ),
      ])
    },
  )
  let host = @UiNativeTesting.MockNativeHost::new(
    viewport_w=640.0,
    viewport_h=480.0,
  )
  (host, @UiNativeReconciler.mount_root(host.host_ops(), comp, (), graph~))
}

///|
test "draggable: moves without styling or layout, is thrown to a stop, says when it rests" {
  let graph = @Reactive.Graph::new()
  let value = @UiNative.AnimValue::new(0.0, graph~)
  let axis = @UiNative.DragAxis::new(value, stops=fn() { [-160.0, 0.0, 160.0] })
  let seen : Array[String] = []
  let (host, root) = drag_page(axis, graph, seen)
  let puck = host.node_by_testid("puck").unwrap()
  let layouts = root.layout_pass_count()
  let patches = host.visual_patch_count()
  host.pointer_down(puck, 0.0, 0.0, time_ms=0.0)
  for i in 1..<=10 {
    let at = (i * 6).to_double()
    host.pointer_move(puck, at, 0.0, time_ms=i.to_double() * 8.0)
  }
  let (tx, _, _, _) = host.transform_of(puck)
  assert_eq(tx, 60.0)
  assert_eq(root.layout_pass_count(), layouts)
  assert_eq(host.visual_patch_count(), patches)
  host.pointer_up(puck, 60.0, 0.0, time_ms=80.0)
  assert_eq(value.target(), 160.0)
  assert_eq(seen, ["grab", "drop"])
  for _ in 0..<120 {
    ignore(root.advance_frame_ms(16.0))
  }
  let (tx, _, _, _) = host.transform_of(puck)
  assert_eq(tx, 160.0)
  assert_eq(seen, ["grab", "drop", "rest"])
  root.dispose()
}

///|
test "draggable: with less motion it is there at once" {
  let graph = @Reactive.Graph::new()
  let value = @UiNative.AnimValue::new(0.0, graph~)
  let axis = @UiNative.DragAxis::new(value, stops=fn() { [0.0, 160.0] })
  let (host, root) = drag_page(axis, graph, [])
  root.set_reduce_motion(true)
  axis.go_to(160.0)
  ignore(root.advance_frame_ms(16.0))
  let puck = host.node_by_testid("puck").unwrap()
  let (tx, _, _, _) = host.transform_of(puck)
  assert_eq(tx, 160.0)
  root.dispose()
}

///|
test "draggable: the arrow keys go the way they point" {
  let graph = @Reactive.Graph::new()
  let value = @UiNative.AnimValue::new(0.0, graph~)
  let axis = @UiNative.DragAxis::new(value, stops=fn() { [-160.0, 0.0, 160.0] })
  let seen : Array[String] = []
  let (host, root) = drag_page(axis, graph, seen)
  let puck = host.node_by_testid("puck").unwrap()
  let press = fn(key : String) {
    host.press_key(puck, key)
    for _ in 0..<120 {
      ignore(root.advance_frame_ms(16.0))
    }
    let (tx, _, _, _) = host.transform_of(puck)
    tx
  }
  assert_eq(press("ArrowLeft"), -160.0)
  assert_eq(press("ArrowRight"), 0.0)
  assert_eq(press("End"), 160.0)
  assert_eq(press("Home"), -160.0)
  assert_eq(seen, ["rest", "rest", "rest", "rest"])
  root.dispose()
}
