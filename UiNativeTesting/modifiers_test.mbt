///|
test "a click and a key press carry the modifiers held" {
  let log : Array[String] = []
  let note = fn(name : String, ev : @Ui.DomEventPayload) {
    log.push(
      "\{name} \{ev.key()} \{ev.shift_key()} \{ev.meta_key()} \{ev.ctrl_key()}",
    )
  }
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Mods",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @Ui.ViewBuilder::make("ui:row_button")
      .prop_str("testid", "row")
      .on_ex("click", fn(ev) {
        note("click", ev)
        None
      })
      .on_ex("keydown", fn(ev) {
        note("key", ev)
        None
      })
      .children([])
    },
  )
  let (host, root) = @UiNativeTesting.mount_root(comp, ())
  let row = host.node_by_testid("row").unwrap()
  host.click(row)
  host.hold_modifiers(shift=true, meta=true)
  host.click(row)
  host.hold_modifiers(shift=true)
  host.press_key(row, "ArrowDown")
  assert_eq(log, [
    "click  false false false", "click  true true false", "key ArrowDown true false false",
  ])
  root.dispose()
}
