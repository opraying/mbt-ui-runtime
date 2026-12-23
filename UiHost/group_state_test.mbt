///|
test "group-*: a child follows the hover and keyboard focus of the group around it" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=400.0,
    viewport_h=300.0,
  )
  let session = @UiHost.UiHostSession::new(mock.host_ops())
  session.begin_batch()
  let mk = fn(id : String) {
    let btn = session.create_node(RowButton)
    session.set_prop(btn, TestId(id))
    session.set_class(btn, "group/option flex-row")
    session.set_event_listener(btn, has_events=true, Some(fn(_ev) { () }))
    let wrap = session.create_node(HStack)
    let dot = session.create_node(HStack)
    session.set_prop(dot, TestId("\{id}-dot"))
    session.set_class(
      dot, "w-4 h-4 bg-white group-hover/option:bg-black group-focus-visible/option:outline-2",
    )
    session.insert_before(session.root_id(), btn)
    session.insert_before(btn, wrap)
    session.insert_before(wrap, dot)
    btn
  }
  let a = mk("a")
  ignore(mk("b"))
  session.end_batch()
  let nid = fn(id : String) { mock.node_by_testid(id).unwrap() }
  let red = fn(id : String) {
    mock.visuals_of(nid(id)).unwrap().view.background.r()
  }
  let ringed = fn(id : String) {
    mock.visuals_of(nid(id)).unwrap().view.outline is Some(o) && o.is_visible()
  }
  mock.hover(nid("a"), true)
  assert_eq((red("a-dot"), red("b-dot")), (0, 255))
  mock.hover(nid("a"), false)
  assert_eq(red("a-dot"), 255)
  mock.focus(nid("a"), true)
  assert_eq((ringed("a-dot"), ringed("b-dot")), (true, false))
  mock.focus(nid("b"), true)
  assert_eq((ringed("a-dot"), ringed("b-dot")), (false, true))
  mock.focus(nid("b"), false)
  assert_false(ringed("b-dot"))

  // No longer a group: nothing left over.
  mock.hover(nid("a"), true)
  assert_eq(red("a-dot"), 0)
  session.begin_batch()
  session.set_class(a, "flex-row")
  session.end_batch()
  assert_eq(red("a-dot"), 255)
}

///|
test "group-aria-invalid: the state a group is given reaches what is in it" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=400.0,
    viewport_h=300.0,
  )
  let session = @UiHost.UiHostSession::new(mock.host_ops())
  session.begin_batch()
  let field = session.create_node(VStack)
  session.set_class(field, "group/field flex-col")
  session.set_prop(field, CustomProp("data_state", Str("idle")))
  let row = session.create_node(HStack)
  let box = session.create_node(HStack)
  session.set_prop(box, TestId("box"))
  session.set_class(
    box, "w-4 h-4 bg-white group-aria-invalid/field:bg-black focus-visible:outline-2",
  )
  session.insert_before(session.root_id(), field)
  session.insert_before(field, row)
  session.insert_before(row, box)
  session.end_batch()
  let shade = fn() {
    mock.visuals_of(mock.node_by_testid("box").unwrap()).unwrap().view.background.r()
  }
  assert_eq(shade(), 255)
  session.begin_batch()
  session.set_prop(field, CustomProp("data_state", Str("invalid")))
  session.end_batch()
  assert_eq(shade(), 0)
  session.begin_batch()
  session.set_prop(field, CustomProp("data_state", Str("idle")))
  session.end_batch()
  assert_eq(shade(), 255)
}
