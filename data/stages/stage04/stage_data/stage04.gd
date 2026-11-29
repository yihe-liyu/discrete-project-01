extends CoroutineScript

var _stage_director: StageDirector

var 发弹次数1: int = diff_pick([47, 94, 188, 376])
var 发弹间隔1: float = diff_pick([1.6, 0.8, 0.4, 0.2])

var 发弹次数2: int = diff_pick([40, 80, 160, 200])
var 发弹间隔2: float = diff_pick([0.2, 0.1, 0.05, 0.04])

var 发射次数1: int = diff_pick([14, 14, 28, 28])
var 发射个数1: int = diff_pick([4, 8, 8, 12])


## 彩虹狙：七发同点低透明重叠，之后按发射角逐轮展开成七彩。
const RAINBOW_COUNT := 7
## 中间固定空隙的半角。
const CENTER_GAP_DEGREES := 9.0
## 单侧扇角目标值；改动它会自动追到新目标。
var MAX_FAN_DEGREES: float = 75.0
## 扇角追赶目标的速度（度/秒）。
const FAN_DEGREES_PER_SECOND := 9.0
var _fan_degrees_current: float = 0.0
var _rainbow_alpha_time: float = 0.0
## 发射时透明度：开局叠白，随后逐轮恢复。
const RAINBOW_ALPHA_START := 0.18
const RAINBOW_ALPHA_END := 1.0
## 透明度从低到满恢复所需的秒数（按时间，不按发射轮数）。
const RAINBOW_ALPHA_SECONDS := 8.0
## 发射点离自机小于这个距离时，本轮偶数狙不发射。
const RAINBOW_MIN_PLAYER_DISTANCE := 180.0
## 当前是第几轮彩虹狙；用来逐轮增大发射角间隔。
var _rainbow_volley: int = 0
var _rainbow_specs: Array[SpawnSpec] = []
## 彩虹狙发射点；后续要改位置直接改这里。
var origin: Vector2 = Vector2(GameConfig.FIELD_CENTER_X, GameConfig.FIELD_TOP + 8.0)
var _origin_from: Vector2 = origin
var _origin_target: Vector2 = origin
var _origin_elapsed: float = 0.0
var _origin_duration: float = 0.0

## 供 timeline / 外部调用：平滑修改彩虹狙发射点。
## duration <= 0 时立即改变；否则在 duration 秒内连续插值。
func set_origin(next_origin: Vector2, duration: float = 0.0) -> void:
	_origin_from = origin
	_origin_target = next_origin
	_origin_elapsed = 0.0
	_origin_duration = maxf(duration, 0.0)
	if _origin_duration <= 0.0:
		origin = next_origin


func _tick(p_ctx: StageContext) -> Variant:
	var dt := get_dt()
	if _origin_duration > 0.0:
		_origin_elapsed += dt
		var t := clampf(_origin_elapsed / _origin_duration, 0.0, 1.0)
		var eased := t * t * (3.0 - 2.0 * t)
		origin = _origin_from.lerp(_origin_target, eased)
		if t >= 1.0:
			_origin_duration = 0.0

	# 第一次发射之前不推进扇角/透明度，先让七颗完全叠在一起。
	if _rainbow_volley > 0:
		_fan_degrees_current = move_toward(
			_fan_degrees_current, MAX_FAN_DEGREES, FAN_DEGREES_PER_SECOND * dt)
		_rainbow_alpha_time += dt
	return super._tick(p_ctx)


func start(p_ctx: StageContext, p_target: Node2D = null):
	ctx = p_ctx
	if p_target: target = p_target

	_stage_director = StageDirector.new(ctx)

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

	timeline.at(24.0).do(func():
		set_origin(Vector2(GameConfig.FIELD_CENTER_X + 140, GameConfig.FIELD_TOP + 200.0),
			4)
	)
	timeline.at(22.0).every(发弹间隔2).times(发弹次数2).do(func():
		var spec := SpawnSpec.new().enemy().blend(true).tex("米弹")\
							 .speed(RNG.randi_range(200, 250)).color(Color.WHITE).grace(2)
		spec.with_behavior(
			BulletBehaviors.turn_over(
				deg_to_rad(-80.0),
				RNG.randf_range(2, 5),
				RNG.randf_range(1.5, 3.5)))
		ctx.bullets.shoot(spec, Vector2(RNG.randi_range(0, 128), 0), Vector2(0.5, 1).rotated(RNG.randf_range(-0.5, 0.5)))
	)
	for i in 发射次数1 * 2:
		timeline.at(12.0 + i * 0.2).do(func():
			var 发射方向 = Vector2.DOWN
			var spec := SpawnSpec.new().enemy().blend(true)\
				.tex("鳞弹").grace(2)\
				.color(Color.from_hsv(float(i) / 发射次数1, 0.85, 1.0))
			p_ctx.audio.play_sfx(AssetRegistry.sounds["shoot"])
			发射方向 = 发射方向.rotated(发射次数1 / TAU * i * 3)
			for j in diff_pick([1, 1, 2, 2]):
				spec.speed((50 + i * diff_pick([10, 10, 5, 5])) * (j + 1))
				ctx.bullets.shoot_spread(spec, 发射个数1, TAU, 发射方向,
					Vector2(GameConfig.FIELD_LEFT, clamp(GameConfig.FIELD_BOTTOM - i * (896.0 / 发射次数1), GameConfig.FIELD_TOP, GameConfig.FIELD_BOTTOM)))
				发射方向 = 发射方向.rotated(TAU / 发射次数1 / 2.0)
		)

	timeline.at(30.0).do(func():
		MAX_FAN_DEGREES = 0
		set_origin(Vector2(GameConfig.FIELD_CENTER_X - 115, GameConfig.FIELD_TOP + 450.0),
			4)
	)
	timeline.at(30.0).every(发弹间隔2).times(发弹次数2).do(func():
		var spec := SpawnSpec.new().enemy().blend(true).tex("米弹")\
							 .speed(RNG.randi_range(200, 250)).color(Color.WHITE).grace(2)
		spec.with_behavior(
			BulletBehaviors.turn_over(
				deg_to_rad(80.0),
				RNG.randf_range(2, 5),
				RNG.randf_range(1.5, 3.5)))
		ctx.bullets.shoot(spec, Vector2(RNG.randi_range(714, 832), 0), Vector2(-0.5, 1).rotated(RNG.randf_range(-0.5, 0.5)))
	)
	for i in 发射次数1 * 2:
		timeline.at(38.0 + i * 0.2).do(func():
			var 发射方向 = Vector2.DOWN
			var spec := SpawnSpec.new().enemy().blend(true)\
				.tex("鳞弹").grace(2)\
				.color(Color.from_hsv(float(i) / 发射次数1, 0.85, 1.0))
			p_ctx.audio.play_sfx(AssetRegistry.sounds["shoot"])
			发射方向 = 发射方向.rotated(发射次数1 / TAU * i * 3)
			for j in diff_pick([1, 1, 2, 2]):
				spec.speed((50 + i * diff_pick([10, 10, 5, 5])) * (j + 1))
				ctx.bullets.shoot_spread(spec, 发射个数1, TAU, 发射方向,
					Vector2(GameConfig.FIELD_RIGHT, clamp(GameConfig.FIELD_BOTTOM - i * (896.0 / 发射次数1), GameConfig.FIELD_TOP, GameConfig.FIELD_BOTTOM)))
				发射方向 = 发射方向.rotated(TAU / 发射次数1 / 2.0)
		)

	timeline.at(38.0).do(func():
		set_origin(Vector2(GameConfig.FIELD_CENTER_X, GameConfig.FIELD_TOP + 250.0),
			6)
	)

	timeline.at(48.0).do(func():
		MAX_FAN_DEGREES = 75
		set_origin(Vector2(GameConfig.FIELD_CENTER_X, GameConfig.FIELD_BOTTOM - 8.0),
			8)
	)

	# 偶数狙：同一次发射、左右各 7 颗；左边向左侧展开，右边向右侧展开。
	timeline.at(1.0).every(发弹间隔1).times(发弹次数1).do(func():
		var 发射方向 := Vector2.DOWN
		var 自机 := ctx.player.get_player()
		if is_instance_valid(自机):
			# 发射点贴到自机身上时直接跳过这一轮，避免脸上生成弹幕。
			if origin.distance_to(自机.global_position) < RAINBOW_MIN_PLAYER_DISTANCE:
				return
			发射方向 = (自机.global_position - origin).normalized()
		var 进度 := clampf(_rainbow_alpha_time / RAINBOW_ALPHA_SECONDS, 0.0, 1.0)
		# 只改发射时的 tint alpha，不碰弹道/角度逻辑。
		var 透明度 := lerpf(RAINBOW_ALPHA_START, RAINBOW_ALPHA_END, 进度)
		for spec in _rainbow_specs:
			spec.tint.a = 透明度
		var 中心角 := deg_to_rad(CENTER_GAP_DEGREES)
		var 单侧扇角 := deg_to_rad(_fan_degrees_current)
		p_ctx.audio.play_sfx(AssetRegistry.sounds["kira"])
		for side in [-1.0, 1.0]:
			for i in RAINBOW_COUNT:
				var t := float(i) / float(RAINBOW_COUNT - 1)
				var 方向 := 发射方向.rotated(side * (中心角 + 单侧扇角 * t))
				ctx.bullets.shoot(_rainbow_specs[i], origin, 方向)
		_rainbow_volley += 1
	)

	super.start(ctx, target)
