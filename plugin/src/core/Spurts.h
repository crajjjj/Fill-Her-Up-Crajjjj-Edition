#pragma once

#include <algorithm>
#include <cmath>
#include <cstdint>

// How a leak comes out: in spurts, not as from a tap. Each falls as a rope of its own, with
// drips in between. The first ones are strong and weaken; after them a spurt holds what
// has run out of the pool since the last, so over time the amount is the pool's.
// Millilitres and seconds, nothing of the game in here.

class Spurts
{
public:
	static constexpr float kEvery = 0.85f;   // seconds from one spurt to the next, give or take a quarter
	static constexpr float kWeaker = 0.72f;  // the first ones: each that much of the one before
	static constexpr float kRise = 0.08f;    // seconds to the top of a spurt
	static constexpr float kFall = 0.11f;    // it then dies away: a third is left after this long
	static constexpr float kSpan = 0.5f * kRise + kFall;  // a spurt's volume for a top of 1

	// a_first: the top of the first spurt, millilitres a second
	explicit Spurts(float a_first, std::uint32_t a_seed = 1) :
		_opening(std::max(a_first, 0.0f)), _random(a_seed ? a_seed : 1u) {}

	// The flow now. a_mean: what runs out of the pool, millilitres a second
	float Step(float a_delta, float a_mean)
	{
		_owed += std::max(a_mean, 0.0f) * a_delta;
		_time += a_delta;
		if (_time >= _wait) {
			_time = _wait > 0.0f ? std::min(_time - _wait, a_delta) : 0.0f;
			_wait = kEvery * Range(0.75f, 1.25f);
			_top = std::max(_opening, _owed / kSpan * Range(0.8f, 1.2f));
			_owed = std::max(_owed - _top * kSpan, 0.0f);
			_opening *= kWeaker;
		}
		return _time < kRise ? _top * _time / kRise : _top * std::exp((kRise - _time) / kFall);
	}

private:
	float Range(float a_low, float a_high)
	{
		_random ^= _random << 13;
		_random ^= _random >> 17;
		_random ^= _random << 5;
		return a_low + (a_high - a_low) * static_cast<float>(_random >> 8) * (1.0f / 16777216.0f);
	}

	float         _opening;
	float         _top{ 0.0f };
	float         _time{ 0.0f };
	float         _wait{ 0.0f };  // 0: the first spurt begins with the first step
	float         _owed{ 0.0f };
	std::uint32_t _random;
};
