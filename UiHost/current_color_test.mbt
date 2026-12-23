///|
test "current_color: a drawing takes the colour of the text around it" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=200.0,
    viewport_h=100.0,
  )
  let ops = mock.host_ops()
  let shown : Array[(Double, Double, Double)] = []
  ops.custom_views["canvas"] = @UiHostCore.HostCustomViewSpec::make(
    create=fn() { (ops.create_node)(Custom("canvas")) },
    set_prop=fn(_n, prop) {
      if prop is CustomProp("batch", Bytes(bytes)) &&
        @UiCanvas.draw_batch_decode(bytes)
        is Some([FillRect(_, _, _, _, r, g, b, _), ..]) {
        shown.push((r, g, b))
      }
    },
  )
  let square = fn(size : Double) -> @UiHostCore.HostPropValue {
    let batch = @UiCanvas.DrawBatchBuilder::new()
    batch.fill_rect(0.0, 0.0, size, size, 0.0, 0.0, 0.0)
    Bytes(batch.to_bytes())
  }
  let session = @UiHost.UiHostSession::new(ops)
  let button = session.create_node(VStack)
  session.set_class(button, "text-[#ff0000]")
  let icon = session.create_node(Custom("canvas"))
  session.set_raw_prop(icon, "current_color", Bool(true))
  session.set_raw_prop(icon, "batch", square(8.0))
  session.insert_before(button, icon)
  session.insert_before(session.root_id(), button)
  session.flush()
  assert_eq(shown[shown.length() - 1], (1.0, 0.0, 0.0))
  // The text changes colour, and the drawing with it.
  session.set_class(button, "text-[#0000ff]")
  session.flush()
  assert_eq(shown[shown.length() - 1], (0.0, 0.0, 1.0))
  // Another drawing comes in the same colour.
  session.set_raw_prop(icon, "batch", square(9.0))
  assert_eq(shown[shown.length() - 1], (0.0, 0.0, 1.0))
  // With no colour around it, it is dark on light and light on dark.
  session.set_class(button, "")
  session.flush()
  assert_true(shown[shown.length() - 1].0 < 0.3)
  session.set_dark_mode(true)
  session.flush()
  assert_true(shown[shown.length() - 1].0 > 0.7)
  // So it does in a box with other styles, and with styles of its own.
  session.set_class(button, "p-2 bg-surface")
  session.set_class(icon, "shrink-0")
  session.flush()
  assert_true(shown[shown.length() - 1].0 > 0.7)
  // Hosts paint after a flush; a pass that only restyles is one as well.
  let paints = Ref(0)
  ignore(session.add_after_flush_hook(fn() { paints.val += 1 }))
  session.set_dark_mode(false)
  assert_eq(paints.val, 1)
  assert_true(shown[shown.length() - 1].0 < 0.3)
  session.dispose()
}
