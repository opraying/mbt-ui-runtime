///|
test "set_events reports click / keydown handler families to the host" {
  let masks : Map[Int32, UInt32] = Map([])
  let mut next_id : Int32 = 1
  let host : HostOps[Int32] = HostOps::make(
    root_node=fn() { 0 },
    create_node=fn(_k) {
      let id = next_id
      next_id += 1
      id
    },
    insert_before=fn(_p, _c, _b) { () },
    detach_node=fn(_c) { () },
    destroy_node=fn(_c) { () },
    set_prop=fn(_id, _prop) { () },
    set_listener=fn(_id, _cb) { () },
    set_handled_events=fn(id, mask) { masks[id] = mask },
  )
  let root_comp : @Ui.UiComp[Unit, Bool, Bool, @Ui.NoEnv] = @Ui.UiComp::make(
    "HandledEventsRoot",
    init=fn(ctx) { ctx.set(true) },
    update=fn(ctx, msg) { ctx.set(msg) },
    view=fn(_h, with_click) {
      let panel = @Ui.ViewBuilder::make("ui:vstack").prop_str("testid", "panel")
      let panel = if with_click {
        panel.on_ex("click", fn(_) { None })
      } else {
        panel
      }
      @UiNative.vstack([
        panel.to_node(),
        @Ui.ViewBuilder::make("ui:vstack")
        .on_ex("keydown", fn(_) { None })
        .to_node(),
        @Ui.ViewBuilder::make("ui:vstack")
        .on_ex("click", fn(_) { None })
        .on_ex("keydown", fn(_) { None })
        .to_node(),
        @Ui.ViewBuilder::make("ui:vstack")
        .on_ex("hover", fn(_) { None })
        .to_node(),
        @Ui.ViewBuilder::make("ui:vstack")
        .on_ex("contextmenu", fn(_) { None })
        .to_node(),
        @Ui.ViewBuilder::make("ui:custom:canvas")
        .on_ex("pointerdown", fn(_) { None })
        .to_node(),
      ])
    },
  )
  let root = mount_root_host(host, root_comp, (), auto_flush=true)
  root.flush()
  let seen = masks.values().filter(fn(m) { m != 0U }).collect()
  seen.sort()
  // click-only, keydown-only, both, contextmenu, pointer; hover-only reports nothing.
  assert_eq(seen, [1U, 2U, 3U, 4U, 16U])
  root.send(false)
  root.flush()
  let after = masks.values().filter(fn(m) { m != 0U }).collect()
  after.sort()
  assert_eq(after, [2U, 3U, 4U, 16U])
  root.dispose()
}
