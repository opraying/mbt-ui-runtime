///|
test "a click nobody listens for goes to the nearest listener around it" {
  let mut next_id : Int32 = 1
  let emit : Map[Int32, (@UiHostCore.HostEvent) -> Unit] = Map([])
  let names : Map[String, Int32] = Map([])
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
    set_prop=fn(id, prop) { if prop is TestId(name) { names[name] = id } },
    set_listener=fn(id, cb) { if cb is Some(f) { emit[id] = f } },
  )
  let log : Array[String] = []
  let node = fn(kind : String, name : String) {
    @Ui.ViewBuilder::make(kind).prop_str("testid", name)
  }
  let root_comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Bubble",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_h, _) {
      node("ui:row_button", "row")
      .on_ex("click", fn(_) {
        log.push("row")
        None
      })
      .children([
        node("ui:hstack", "cell")
        .on_ex("dblclick", fn(_) {
          log.push("cell twice")
          None
        })
        .to_node(),
        node("ui:row_button", "button")
        .on_ex("click", fn(_) {
          log.push("button")
          None
        })
        .to_node(),
        node("ui:row_button", "idle").to_node(),
      ])
    },
  )
  let root = mount_root_host(host, root_comp, (), auto_flush=true)
  root.flush()
  let press = fn(name : String) {
    match emit.get(names[name]) {
      Some(f) => f(Press)
      None => log.push("no listener on " + name)
    }
  }
  press("cell")
  press("button")
  assert_eq(log, ["row", "button"])
  root.dispose()
}
