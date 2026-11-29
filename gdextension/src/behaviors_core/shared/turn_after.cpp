#include "native_behavior.h"
#include "behavior_common.h"

namespace godot {

// 到指定时间后把速度方向转固定角度；每颗弹独立参数，转一次后继续直线。
struct TurnAfterState {
	float age = 0.0f;
	float turned = 0.0f;
};

struct TurnAfterParams {
	float angle = 0.0f;
	float delay = 0.0f;
};

static void turn_after_init(float *p_state, const float *p_params) {
	(void)p_params;
	behavior::State<TurnAfterState> state(p_state);
	*state = TurnAfterState{};
}

static void turn_after_tick(float *p_state, const float *p_params,
		NativeBehaviorContext &p_ctx, NativeBehaviorOutcome &p_out, float p_dt) {
	(void)p_out;
	behavior::State<TurnAfterState> state(p_state);
	const auto p = behavior::params_as<TurnAfterParams>(p_params);
	state->age += p_dt;
	if (state->turned < 0.5f && state->age >= p.delay) {
		behavior::rotate(p_ctx, p.angle);
		state->turned = 1.0f;
	}
}

void register_turn_after() {
	REGISTER_BEHAVIOR("turn_after", TurnAfterState, TurnAfterParams,
		&turn_after_init, &turn_after_tick);
}

} // namespace godot
