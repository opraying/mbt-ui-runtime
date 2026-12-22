///|
test "a row and its label restyle together" {
  let row = fn(id : String, on : Bool) {
    @Ui.ViewBuilder::make("ui:row_button")
    .prop_str("testid", id)
    .prop_str(
      "class",
      "h-[30] px-2 flex-row " + (if on { "bg-white" } else { "bg-transparent" }),
    )
    .children([
      @UiNative.label(
        id,
        class=if on {
          "text-[13] font-medium truncate flex-1 min-w-0"
        } else {
          "text-[13] font-normal truncate flex-1 min-w-0"
        },
      ),
    ])
  }
  let comp : @Ui.UiComp[Unit, Int32, Int32, @Ui.NoEnv] = @Ui.UiComp::make(
    "RowLabel",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, i) { ctx.set(i) },
    view=fn(_ctx, at) {
      @UiNative.vstack([row("a", at == 0), row("b", at == 1)])
    },
  )
  let (host, root) = @UiNativeTesting.mount_root(comp, ())
  let weight = fn(id : String) {
    let label = host.children_of(host.node_by_testid(id).unwrap())[0]
    host.visuals_of(label).unwrap().text.font_weight
  }
  assert_eq((weight("a"), weight("b")), (500, 400))
  root.send(1)
  root.flush()
  assert_eq((weight("a"), weight("b")), (400, 500))
  root.dispose()
}
