#include "native_behavior.h"
#include "behavior_common.h"

namespace godot {

// 在 duration 秒内，把速度方向连续转过 angle 弧度；delay 秒后才开始。
// 每颗弹独立参数，适合做弧线/扫射而不是瞬间折线。
struct TurnOverState {
	float age = 0.0f;
	float turn_age = 0.0f;
	float done = 0.0f;
};

struct TurnOverParams {
	float angle = 0.0f;
	float duration = 0.0f;
	float delay = 0.0f;
};

static void turn_over_init(float *p_state, const float *p_params) {
	(void)p_params;
	behavior::State<TurnOverState> state(p_state);
	*state = TurnOverState{};
}

static void turn_over_tick(float *p_state, const float *p_params,
		NativeBehaviorContext &p_ctx, NativeBehaviorOutcome &p_out, float p_dt) {
	(void)p_out;
	behavior::State<TurnOverState> state(p_state);
	const auto p = behavior::params_as<TurnOverParams>(p_params);
	state->age += p_dt;
	if (state->done >= 0.5f || state->age < p.delay) {
		return;
	}
	if (p.duration <= 0.0001f) {
		behavior::rotate(p_ctx, p.angle);
		state->done = 1.0f;
		return;
	}
	float step = p_dt;
	if (state->turn_age + step > p.duration) {
		step = p.duration - state->turn_age;
	}
	if (step <= 0.0f) {
		state->done = 1.0f;
		return;
	}
	behavior::rotate(p_ctx, p.angle * (step / p.duration));
	state->turn_age += step;
	if (state->turn_age >= p.duration) {
		state->done = 1.0f;
	}
}

void register_turn_over() {
	REGISTER_BEHAVIOR("turn_over", TurnOverState, TurnOverParams,
		&turn_over_init, &turn_over_tick);
}

} // namespace godot
