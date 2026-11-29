extends CoroutineScript

var _stage_director: StageDirector
## 彩虹狙：七发同点低透明重叠，之后按发射角逐轮展开成七彩。
const RAINBOW_COUNT := 7
## 当前是第几轮彩虹狙；用来逐轮增大发射角间隔。
var _rainbow_volley: int = 0
var _rainbow_specs: Array[SpawnSpec] = []
## 原本的偶数狙：一次两发，保留原节奏。
var _even_sniper_spec: SpawnSpec

func start(p_ctx: StageContext, p_target: Node2D = null):
	ctx = p_ctx
	if p_target: target = p_target

	_stage_director = StageDirector.new(ctx)

	_even_sniper_spec = SpawnSpec.new().enemy().blend(true).tex("小玉") \
		.color(Color(0.95, 0.72, 0.8)).speed(230.0)

	for i in RAINBOW_COUNT:
		var rainbow_color := Color.from_hsv(float(i) / float(RAINBOW_COUNT), 0.85, 1.0, 0.18)
		_rainbow_specs.append(
			SpawnSpec.new().enemy().blend(true).tex("小玉")
				.color(rainbow_color).speed(230.0))

	var timeline: Timeline = start_timeline()
	var 标题纹理: Texture2D = preload("res://assets/Textures/front/logo/logo4.png")

	# 0s: BGM
	timeline.at(0.0).do(func(): _stage_director.stage_bgm())

	timeline.at(9.0).do(func():
		ctx.stage.show_logo(标题纹理, Vector2(GameConfig.FIELD_CENTER_X, 250))
	)

	# 偶数狙：保持原来的两发、原节奏。
	timeline.at(1.0).every(0.2).times(120).do(func():
		var origin := Vector2(GameConfig.FIELD_CENTER_X, GameConfig.FIELD_TOP + 8.0)
		var 发射方向 := Vector2.DOWN
		var 自机 := ctx.player.get_player()
		if is_instance_valid(自机):
			发射方向 = (自机.global_position - origin).normalized()
		ctx.bullets.shoot_spread(
			_even_sniper_spec, 2, deg_to_rad(5.0), 发射方向, origin,
			AssetRegistry.sounds["shoot"])
	)

	# 彩虹狙：左右两个发射点，各 7 颗；左边向左侧展开，右边向右侧展开。
	timeline.at(2.0).every(1.2).times(30).do(func():
		var 自机 := ctx.player.get_player()
		var 进度 := clampf(float(_rainbow_volley) / 40.0, 0.0, 1.0)
		var 角间隔 := deg_to_rad(lerpf(0.2, 10.0, 进度))
		for side in [-1.0, 1.0]:
			var origin := Vector2(
				GameConfig.FIELD_CENTER_X + side * 220.0,
				GameConfig.FIELD_TOP + 8.0)
			var 发射方向 := Vector2.DOWN
			if is_instance_valid(自机):
				发射方向 = (自机.global_position - origin).normalized()
			for i in RAINBOW_COUNT:
				var 方向 := 发射方向.rotated(side * float(i) * 角间隔)
				ctx.bullets.shoot(_rainbow_specs[i], origin, 方向)
		_rainbow_volley += 1
		AudioManager.play_sfx(AssetRegistry.sounds["shoot"])
	)

	super.start(ctx, target)
