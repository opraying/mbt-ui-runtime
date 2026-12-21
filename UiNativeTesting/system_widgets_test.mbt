///|
priv enum SysDemoMsg {
  Pressed
  Toggled(Bool)
  Slid(Double)
  Picked(String)
}

///|
priv struct SysDemoModel {
  clicks : Int32
  enabled : Bool
  level : Double
  tab : String
}

///|
test "UiKitSystem portable native controls schedule without Tailwind visuals" {
  let send : Ref[(SysDemoMsg) -> Unit] = Ref(fn(_) { () })
  let comp : @Ui.UiComp[Unit, SysDemoModel, SysDemoMsg, @Ui.NoEnv] = @Ui.UiComp::make(
    "SystemWidgetsDemo",
    init=fn(ctx) {
      ctx.set({ clicks: 0, enabled: false, level: 0.4, tab: "a", })
    },
    update=fn(ctx, msg) {
      let m = ctx.model()
      match msg {
        Pressed => ctx.set({ ..m, clicks: m.clicks + 1, })
        Toggled(v) => ctx.set({ ..m, enabled: v, })
        Slid(v) => ctx.set({ ..m, level: v, })
        Picked(v) => ctx.set({ ..m, tab: v, })
      }
    },
    view=fn(_ctx, m) {
      @UiNative.box(
        class="p-4 gap-3 items-start bg-slate-900",
        testid="container",
        [
          @UiKitSystem.button(
            "Mini Action",
            on_press=fn() { (send.val)(Pressed) },
            bezel=Push,
            size=Mini,
            testid="mac_mini",
          ),
          @UiKitSystem.button(
            "Large Glass",
            on_press=fn() { (send.val)(Pressed) },
            bezel=Glass,
            size=Large,
            testid="mac_large",
          ),
          @UiKitSystem.switch(
            checked=@Ui.Bind::of(m.enabled, fn(v) { (send.val)(Toggled(v)) }),
            testid="ios_sw",
          ),
          @UiKitSystem.slider(
            value=@Ui.Bind::of(m.level, fn(v) { (send.val)(Slid(v)) }),
            min=0.0,
            max=1.0,
            testid="and_slider",
          ),
          @UiKitSystem.segmented(
            [("a", "Alpha"), ("b", "Beta")],
            selected=@Ui.Bind::of(m.tab, fn(v) { (send.val)(Picked(v)) }),
            testid="ios_seg",
          ),
          @UiKitSystem.checkbox(
            "GTK Check",
            checked=@Ui.Bind::of(m.enabled, fn(v) { (send.val)(Toggled(v)) }),
            testid="gtk_chk",
          ),
          @UiKitSystem.progress(value=m.level, testid="win_prog"),
        ],
      )
    },
  )
  let (host, root) = @UiNativeTesting.mount_root(comp, ())
  send.val = fn(msg) { root.send(msg) }
  let mini_id = host.node_by_testid("mac_mini").unwrap()
  let large_id = host.node_by_testid("mac_large").unwrap()
  let ios_sw_id = host.node_by_testid("ios_sw").unwrap()
  let and_slider_id = host.node_by_testid("and_slider").unwrap()
  let ios_seg_id = host.node_by_testid("ios_seg").unwrap()
  let gtk_chk_id = host.node_by_testid("gtk_chk").unwrap()
  let win_prog_id = host.node_by_testid("win_prog").unwrap()

  // All system widgets run ChromeMode::System with intrinsic sizing and zero Tailwind box fill
  for
    id in [
      mini_id, large_id, ios_sw_id, and_slider_id, ios_seg_id, gtk_chk_id, win_prog_id,
    ] {
    let vis = host.visuals_of(id).unwrap()
    match vis.chrome_mode {
      System(_) => ()
      Styled => abort("expected System chrome on UiNativeSystem widget")
    }
    assert_eq(vis.view.background.a(), 0)
    assert_true(vis.uses_intrinsic_measure)
  }

  // ControlSize scaling affects intrinsic layout frames through Taffy
  let mini_frame = root.frame_of(mini_id).unwrap()
  let large_frame = root.frame_of(large_id).unwrap()
  assert_true(large_frame.h > mini_frame.h)
  assert_true(large_frame.w > mini_frame.w)
  // Vertical Taffy gap scheduling positions large button strictly below mini button
  assert_true(large_frame.y >= mini_frame.y + mini_frame.h + 12.0 - 0.5)

  // Interactive events route back into Effect UI model cleanly
  host.click(mini_id)
  assert_eq(root.model().clicks, 1)
  host.toggle_bool(ios_sw_id, true)
  assert_eq(root.model().enabled, true)
  host.change_num(and_slider_id, 0.75)
  assert_true((root.model().level - 0.75).abs() < 1.0e-6)
  host.select_item(ios_seg_id, "b")
  assert_eq(root.model().tab, "b")
  root.dispose()
}

///|
/// Platform modules (`UiKitMacos`, `UiKitIos`, …) can be imported on every
/// platform; off their own platform their native controls render nothing.
test "platform-module controls render only where their module is available" {
  let avail = [
    @UiKitMacos.is_available(),
    @UiKitIos.is_available(),
    @UiKitAndroid.is_available(),
    @UiKitLinux.is_available(),
    @UiKitWindows.is_available(),
  ]
  assert_true(avail.filter(fn(a) { a }).length() <= 1)
  let nodes : Array[@Ui.ViewNode[SysDemoMsg, @Ui.NoEnv]] = [
    @UiKitMacos.ns_button("x"),
    @UiKitIos.ui_switch(),
    @UiKitAndroid.android_seek_bar(),
    @UiKitLinux.gtk_check_button("x"),
    @UiKitWindows.win32_progress_bar(),
  ]
  for i, n in nodes {
    assert_eq(n.to_vnode() is Empty, !avail[i])
  }
}
