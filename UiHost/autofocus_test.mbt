///|
test "autofocus takes the keyboard when it appears, and again only when re-armed" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=320.0,
    viewport_h=240.0,
  )
  let session = @UiHost.UiHostSession::new(mock.host_ops())
  let other = session.create_node(TextField)
  session.insert_before(session.root_id(), other)
  let field = session.create_node(TextField)
  let arm = fn(on : Bool) {
    session.set_prop(
      field,
      @UiHostCore.decode_host_prop("autofocus", Bool(on)).unwrap(),
    )
  }
  let focused = fn(id : Int32) { session.get_node(id).unwrap().focused }
  arm(true)
  session.insert_before(session.root_id(), field)
  assert_false(focused(field))
  session.flush()
  assert_true(focused(field))
  // The user moves on: rendering the same prop again does not pull it back.
  ignore(
    session.run_host_effect_on_live("native_focus", session.get_node(other), ""),
  )
  arm(true)
  session.flush()
  assert_true(focused(other))
  arm(false)
  arm(true)
  session.flush()
  assert_true(focused(field))
  session.dispose()
}
