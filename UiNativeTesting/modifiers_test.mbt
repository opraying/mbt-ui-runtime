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

///|
test "dblclick and wheel come as on the web" {
  let log : Array[String] = []
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Events",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @Ui.ViewBuilder::make("ui:row_button")
      .prop_str("testid", "row")
      .on_ex("click", fn(_) {
        log.push("click")
        None
      })
      .on_ex("dblclick", fn(_) {
        log.push("dblclick")
        None
      })
      .on_ex("wheel", fn(ev) {
        log.push("wheel \{ev.delta_x()} \{ev.delta_y()} \{ev.shift_key()}")
        None
      })
      .children([])
    },
  )
  let (host, root) = @UiNativeTesting.mount_root(comp, ())
  let row = host.node_by_testid("row").unwrap()
  host.click(row)
  host.double_click(row)
  assert_eq(
    host.prop_of(row, "custom:wheel_enabled"),
    Some(CustomProp("wheel_enabled", Bool(true))),
  )
  root
  .session()
  .emit_node_event(
    root.session().find_node_by_testid("row").unwrap(),
    @UiHostCore.HostEvent::input(
      Wheel({
        x: 1.0,
        y: 2.0,
        dx: -30.0,
        dy: 4.0,
        precise: true,
        momentum: false,
        phase: Move,
        mods: @UiHostCore.InputModifiers::none(),
        time_ms: 0.0,
      }),
    ),
  )
  assert_eq(log, ["click", "click", "click", "dblclick", "wheel 30 -4 false"])
  root.dispose()
}

///|
test "a copy handler decides what goes to the clipboard" {
  let text = Ref("")
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Copy",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @Ui.ViewBuilder::make("ui:vstack")
      .prop_str("testid", "list")
      .prop_bool("type_select", true)
      .on_ex("copy", fn(ev) {
        if !text.val.is_empty() {
          ev.set_clipboard_text(text.val)
        }
        None
      })
      .children([])
    },
  )
  let (host, root) = @UiNativeTesting.mount_root(comp, ())
  let list = host.node_by_testid("list").unwrap()
  // A list that wants typed letters has to say so.
  assert_eq(
    host.prop_of(list, "custom:type_select"),
    Some(CustomProp("type_select", Bool(true))),
  )
  text.val = "a\tb"
  host.copy(list)
  assert_eq(host.clipboard_text(), "a\tb")
  // Nothing to copy leaves the clipboard alone.
  text.val = ""
  host.copy(list)
  assert_eq(host.clipboard_text(), "a\tb")
  root.dispose()
}
