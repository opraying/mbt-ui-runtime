///|
test "track_scroll: other views follow without styling or layout, on_scroll still hears" {
  let graph = @Reactive.Graph::new()
  let y = @UiNative.AnimValue::new(0.0, graph~)
  let heard : Array[Double] = []
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "TrackScroll",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _m) { ctx.set(()) },
    view=fn(_ctx, _m) {
      @UiNative.vstack([
        @UiNative.box(class="w-20 h-2", testid="bar", [])
        |> @UiNative.bind_scale_x(
          y.interpolate([0.0, 100.0], [0.0, 1.0], extrapolate=Clamp),
        ),
        @UiNative.scroll(
          class="w-40 h-40",
          testid="list",
          on_scroll=fn(_, at) { heard.push(at) },
          [@UiNative.box(class="w-full h-[400px]", [])],
        )
        |> @UiNative.track_scroll(y~),
      ])
    },
  )
  let host = @UiNativeTesting.MockNativeHost::new(
    viewport_w=640.0,
    viewport_h=480.0,
  )
  let root = @UiNativeReconciler.mount_root(host.host_ops(), comp, (), graph~)
  let list = host.node_by_testid("list").unwrap()
  let bar = host.node_by_testid("bar").unwrap()
  let layouts = root.layout_pass_count()
  let patches = host.visual_patch_count()
  host.scroll_to(list, 0.0, 50.0)
  let (_, _, sx, _) = host.transform_of(bar)
  assert_eq(sx, 0.5)
  host.scroll_to(list, 0.0, 240.0)
  let (_, _, sx, _) = host.transform_of(bar)
  assert_eq(sx, 1.0)
  assert_eq(heard, [50.0, 240.0])
  assert_eq(root.layout_pass_count(), layouts)
  assert_eq(host.visual_patch_count(), patches)
  root.dispose()
}
