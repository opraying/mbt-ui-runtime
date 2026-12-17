///|
test "Tailwind platform variants follow UiPlatform" {
  let info = @UiPlatform.PlatformInfo::new(@UiPlatform.Os::Ios)
  let ctx = @UiPlatform.with_info(info, fn() { @Tailwind.TwContext::default() })
  assert_eq(ctx.platform, "ios")
  assert_false(ctx.desktop)
  let catalyst = @UiPlatform.PlatformInfo::new(
    @UiPlatform.Os::Ios,
    catalyst=true,
  )
  let cat_ctx = @UiPlatform.with_info(catalyst, fn() {
    @Tailwind.TwContext::default()
  })
  assert_eq(
    cat_ctx.desktop,
    @UiPlatform.with_info(catalyst, fn() { @UiPlatform.is_desktop() }),
  )
  let now = @Tailwind.TwContext::default()
  assert_eq(now.platform, @UiPlatform.os().name())
}
