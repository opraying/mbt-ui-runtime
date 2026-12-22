///|
test "elapse: reaches the view from a bound attribute" {
  let seen = Ref(0)
  let held = @Reactive.Signal::new(false)
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Elapse",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @Ui.ViewBuilder::make("ui:hstack")
      .prop_str("testid", "msg")
      .dyn_attr("ui_prop:elapse_ms", fn() {
        (if held.get() { 0.0 } else { 1.0 }).to_string()
      })
      .on_ex("elapse", fn(_) {
        seen.val += 1
        None
      })
      .children([])
    },
  )
  let (host, root) = @UiNativeTesting.mount_root(comp, ())
  let node = host.node_by_testid("msg").unwrap()
  assert_eq(
    host.prop_of(node, "custom:elapse_ms"),
    Some(CustomProp("elapse_ms", Num(1.0))),
  )
  root.session().flush()
  let mut spins = 0
  while seen.val == 0 && spins < 2000000 {
    ignore(root.session().advance_frame_ms(16.0))
    spins += 1
  }
  assert_eq(seen.val, 1)
}
