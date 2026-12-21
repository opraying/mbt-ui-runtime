///|
test "appearance: system reports and the app preference derive one effective value" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=200.0,
    viewport_h=100.0,
  )
  let hub = @UiHostCore.HostDeviceHub::new()
  let session = @UiHost.UiHostSession::new(mock.host_ops(), device=hub)
  let seen : Array[Bool] = []
  let unsub = session.on_dark_mode(fn(d) { seen.push(d) })
  assert_eq(session.appearance(), System)
  assert_false(session.is_dark_mode())
  // System: the hub's (system) color scheme applies.
  hub.set_color_scheme(Dark)
  assert_true(session.is_dark_mode())
  assert_true(session.system_dark())
  // An explicit choice holds over hub and host reports.
  session.set_appearance(Light)
  assert_false(session.is_dark_mode())
  hub.set_color_scheme(Light)
  session.set_dark_mode(true)
  assert_false(session.is_dark_mode())
  assert_true(session.system_dark())
  // Back to System: the latest report wins.
  session.set_appearance(System)
  assert_true(session.is_dark_mode())
  // Listeners see each effective change once.
  assert_eq(seen, [true, false, true])
  unsub()
  session.set_appearance(Light)
  assert_eq(seen, [true, false, true])
  assert_eq(@UiHost.Appearance::of_dark(true).resolve(false), true)
  assert_eq(@UiHost.Appearance::System.resolve(true), true)
  session.dispose()
}
