///|
test "focus by the mouse: focus: applies, focus-visible: from the first key on" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=320.0,
    viewport_h=240.0,
  )
  let session = @UiHost.UiHostSession::new(mock.host_ops())
  session.begin_batch()
  let mk = fn(id : String) {
    let box = session.create_node(VStack)
    session.set_prop(box, TestId(id))
    session.set_class(
      box, "w-10 h-10 bg-white focus:bg-black focus-visible:outline-2",
    )
    session.insert_before(session.root_id(), box)
    box
  }
  let a = mk("a")
  let b = mk("b")
  let seen : Array[@UiHostCore.HostEvent] = []
  session.set_event_listener(a, has_events=true, Some(fn(ev) { seen.push(ev) }))
  session.end_batch()
  let look = fn(id : String) {
    let v = mock.visuals_of(mock.node_by_testid(id).unwrap()).unwrap().view
    (v.background.r() == 0, v.outline is Some(o) && o.is_visible())
  }
  mock.focus(a, true, visible=false)
  assert_eq(look("a"), (true, false))
  assert_eq(seen, [Focus(true)])
  // Keys are used: it shows, and listeners do not hear it a second time.
  mock.focus(a, true)
  assert_eq(look("a"), (true, true))
  assert_eq(seen, [Focus(true)])
  mock.focus(b, true, visible=false)
  assert_eq(look("a"), (false, false))
  assert_eq(look("b"), (true, false))
  // A host that does not tell gets the ring, one that did keeps what it said.
  ignore(
    session.run_host_effect_on_live("native_focus", session.get_node(b), ""),
  )
  assert_eq(look("b"), (true, false))
  ignore(
    session.run_host_effect_on_live("native_focus", session.get_node(a), ""),
  )
  assert_eq(look("a"), (true, true))
  session.dispose()
}
