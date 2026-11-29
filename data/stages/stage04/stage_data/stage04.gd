extends CoroutineScript

var _stage_director: StageDirector
## 彩虹狙：七发同点低透明重叠，之后按发射角逐轮展开成七彩。
const RAINBOW_COUNT := 7
## 中间固定空隙的半角。
const CENTER_GAP_DEGREES := 6.0
## 单侧扇角目标值；改动它会自动追到新目标。
var MAX_FAN_DEGREES: float = 75.0
## 扇角追赶目标的速度（度/秒）。
const FAN_DEGREES_PER_SECOND := 9.0
var _fan_degrees_current: float = 0.0
## 发射时透明度：开局叠白，随后逐轮恢复。
const RAINBOW_ALPHA_START := 0.18
const RAINBOW_ALPHA_END := 1.0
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

	# 第一次发射之前扇角保持 0，先让七颗完全叠在一起。
	if _rainbow_volley > 0:
		_fan_degrees_current = move_toward(
			_fan_degrees_current, MAX_FAN_DEGREES, FAN_DEGREES_PER_SECOND * dt)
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

	timeline.at(30.0).do(func():
		set_origin(Vector2(GameConfig.FIELD_CENTER_X - 125, GameConfig.FIELD_TOP + 450.0),
			4)
	)

	timeline.at(38.0).do(func():
		set_origin(Vector2(GameConfig.FIELD_CENTER_X, GameConfig.FIELD_TOP + 250.0),
			6)
	)

	timeline.at(48.0).do(func():
		set_origin(Vector2(GameConfig.FIELD_CENTER_X, GameConfig.FIELD_BOTTOM - 8.0),
			8)
	)

	# 偶数狙：同一次发射、左右各 7 颗；左边向左侧展开，右边向右侧展开。
	timeline.at(1.0).every(0.2).times(360).do(func():
		var 发射方向 := Vector2.DOWN
		var 自机 := ctx.player.get_player()
		if is_instance_valid(自机):
			发射方向 = (自机.global_position - origin).normalized()
		var 进度 := clampf(float(_rainbow_volley) / 40.0, 0.0, 1.0)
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
