extends CoroutineScript

var _stage_director: StageDirector
## 偶数狙：一次两发、围绕自机方向的偶数扇形；复用同一弹型。
var _even_sniper_spec: SpawnSpec

func start(p_ctx: StageContext, p_target: Node2D = null):
	ctx = p_ctx
	if p_target: target = p_target

	_stage_director = StageDirector.new(ctx)

	_even_sniper_spec = SpawnSpec.new().enemy().blend(true).tex("米弹") \
		.color(Color(0.95, 0.72, 0.8)).speed(230.0)

	var timeline: Timeline = start_timeline()
	var 标题纹理: Texture2D = preload("res://assets/Textures/front/logo/logo4.png")

	# 0s: BGM
	timeline.at(0.0).do(func(): _stage_director.stage_bgm())

	timeline.at(9.0).do(func():
		ctx.stage.show_logo(标题纹理, Vector2(GameConfig.FIELD_CENTER_X, 250))
	)

	# 偶数狙：不生成敌人，从屏幕上方固定点一次两发，朝自机方向做偶数小扇形。
	timeline.at(12.0).every(0.75).times(12).do(func():
		var origin := Vector2(GameConfig.FIELD_CENTER_X, GameConfig.FIELD_TOP + 8.0)
		var 发射方向 := Vector2.DOWN
		var 自机 := ctx.player.get_player()
		if is_instance_valid(自机):
			发射方向 = (自机.global_position - origin).normalized()
		ctx.bullets.shoot_spread(
			_even_sniper_spec, 2, deg_to_rad(10.0), 发射方向, origin,
			AssetRegistry.sounds["shoot"])
	)

	super.start(ctx, target)
