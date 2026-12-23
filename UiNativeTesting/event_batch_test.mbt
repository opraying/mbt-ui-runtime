///|
test "what one event changes is laid out once" {
  let graph = @Reactive.Graph::new()
  let wide = graph.signal(10.0)
  let tall = graph.signal(10.0)
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "EventBatch",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _m) { ctx.set(()) },
    view=fn(_ctx, _m) {
      @Ui.ViewBuilder::make("ui:row_button")
      .prop_str("testid", "box")
      .dyn_attr("ui_prop:width", fn() { wide.get().to_string() })
      .dyn_attr("ui_prop:height", fn() { tall.get().to_string() })
      .on_ex("click", fn(_) {
        ignore(wide.set(wide.peek() * 2.0))
        ignore(tall.set(tall.peek() * 3.0))
        None
      })
      .to_node()
    },
  )
  let host = @UiNativeTesting.MockNativeHost::new(
    viewport_w=640.0,
    viewport_h=480.0,
  )
  let root = @UiNativeReconciler.mount_root(host.host_ops(), comp, (), graph~)
  let box = host.node_by_testid("box").unwrap()
  let layouts = root.layout_pass_count()
  host.click(box)
  assert_eq(root.layout_pass_count(), layouts + 1)
  let frame = host.frame_of(box).unwrap()
  assert_eq((frame.w, frame.h), (20.0, 30.0))
  root.dispose()
}
