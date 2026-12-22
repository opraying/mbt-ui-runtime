///|
test "a hover ends with the class that asked for it" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=320.0,
    viewport_h=240.0,
  )
  let session = @UiHost.UiHostSession::new(mock.host_ops())
  let node = session.create_node(RowButton)
  session.insert_before(session.root_id(), node)
  session.set_class(node, "w-10 h-10 hover:bg-red-500")
  session.flush()
  let native = mock.children_of(mock.root_id())[0]
  mock.hover(native, true)
  session.flush()
  let red = fn() { mock.visuals_of(native).unwrap().view.background.r() }
  assert_true(red() > 0)
  // The host stops watching here and never says that the pointer left.
  session.set_class(node, "w-10 h-10")
  session.flush()
  session.set_class(node, "w-10 h-10 hover:bg-red-500")
  session.flush()
  assert_eq(red(), 0)
  session.dispose()
}
