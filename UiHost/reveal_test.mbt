///|
test "two views that come into view in one update are both scrolled to" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=320.0,
    viewport_h=240.0,
  )
  let asked : Array[Int32?] = []
  let base = mock.host_ops()
  let ops = @HostDriverCore.HostOps::make(
    root_node=base.root_node,
    create_node=base.create_node,
    insert_before=base.insert_before,
    detach_node=base.detach_node,
    destroy_node=base.destroy_node,
    set_prop=base.set_prop,
    set_listener=base.set_listener,
    run_host_effect=fn(kind, target, _arg) {
      if kind == "scroll_into_view" {
        asked.push(target)
      }
      "true"
    },
    set_window_title=base.set_window_title,
    commit=base.commit,
    engine_layout=base.engine_layout,
    viewport_size=base.viewport_size,
    titlebar_safe_insets=base.titlebar_safe_insets,
    measure_leaf=base.measure_leaf,
    leaf_baseline=base.leaf_baseline,
    set_frame=base.set_frame,
    set_scroll_content_size=base.set_scroll_content_size,
    set_scroll_offset=base.set_scroll_offset,
    bring_to_front=base.bring_to_front,
    set_popover_frame=base.set_popover_frame,
    apply_visuals=base.apply_visuals,
    apply_layout=base.apply_layout,
    set_tracked_states=base.set_tracked_states,
    custom_views=base.custom_views,
  )
  let session = @UiHost.UiHostSession::new(ops)
  let reveal = @UiHostCore.decode_host_prop("reveal", Bool(true)).unwrap()
  let row = fn() {
    let row = session.create_node(VStack)
    session.set_prop(row, reveal)
    session.insert_before(session.root_id(), row)
    session.get_node(row).unwrap().node
  }
  let one = row()
  let two = row()
  session.flush()
  assert_eq(asked, [Some(one), Some(two)])
  session.flush()
  assert_eq(asked.length(), 2)
  session.dispose()
}
