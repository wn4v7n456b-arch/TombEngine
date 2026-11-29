#include "framework.h"
#include "Game/Hud/Hud.h"

#include "Game/camera.h"
#include "Game/control/control.h"
#include "Game/Hud/PickupSummary.h"
#include "Game/Hud/StatusBars.h"
#include "Game/items.h"
#include "Game/Lara/lara.h"
#include "Game/Lara/lara_helpers.h"
#include "Game/Lara/lara_struct.h"
#include "Renderer/Renderer.h"

using namespace TEN::Math;

namespace TEN::Hud
{
	HudController g_Hud = {};

	// ASHA Build 02: native weapon HUD, no Lua callbacks or weapon changes.
	// Text labels are temporary; the approved HD panel is the next pass.
	namespace
	{
		using namespace TEN::Renderer;

		constexpr int WEAPON_HOLD = 90;
		constexpr int WEAPON_FADE = 22;
		struct AshaWeaponHud
		{
			LaraWeaponType Type = LaraWeaponType::None;
			int Life = 0;
			bool WasDrawn = false;
			bool Initialized = false;
			bool Infinite = false;
			unsigned int AmmoCount = 0;
		};
		AshaWeaponHud weaponHud = {};

		const char* WeaponLabel(LaraWeaponType type)
		{
			switch (type)
			{
			case LaraWeaponType::Pistol: return "PISTOLS";
			case LaraWeaponType::Shotgun: return "SHOTGUN";
			case LaraWeaponType::HK: return "MP5";
			case LaraWeaponType::Revolver: return "REVOLVER";
			case LaraWeaponType::Uzi: return "UZIS";
			case LaraWeaponType::Crossbow: return "CROSSBOW";
			case LaraWeaponType::GrenadeLauncher: return "GRENADE";
			case LaraWeaponType::HarpoonGun: return "HARPOON";
			case LaraWeaponType::RocketLauncher: return "ROCKET";
			default: return nullptr;
			}
		}

		void UpdateWeaponHud(const ItemInfo& item)
		{
			if (item.HitPoints <= 0)
			{
				weaponHud = {};
				return;
			}
			const auto& player = GetLaraInfo(item);
			const auto type = player.Control.Weapon.GunType;
			if (!WeaponLabel(type))
			{
				weaponHud = {};
				return;
			}
			const bool drawn = player.Control.HandStatus == HandStatus::WeaponReady;
			const bool changed = weaponHud.Initialized && weaponHud.Type != type;
			if (drawn || weaponHud.WasDrawn || changed)
				weaponHud.Life = WEAPON_HOLD + WEAPON_FADE;
			else if (weaponHud.Life > 0)
				--weaponHud.Life;
			weaponHud.Initialized = true;
			weaponHud.WasDrawn = drawn;
			weaponHud.Type = type;
			const auto& weapon = player.Weapons[(int)type];
			const auto& ammo = weapon.Ammo[(int)weapon.SelectedAmmo];
			weaponHud.Infinite = ammo.HasInfinite();
			// TEN already consumes one shell per shot. Do not divide by six.
			weaponHud.AmmoCount = ammo.GetCount();
		}

		void DrawWeaponHud(const ItemInfo& item)
		{
			if (weaponHud.Life <= 0 || item.HitPoints <= 0)
				return;
			const auto& player = GetLaraInfo(item);
			if (player.Control.Look.OpticRange != 0)
				return;
			const auto* label = WeaponLabel(weaponHud.Type);
			if (!label)
				return;

			// Original 720-height reference: x=24, y=64, ammo width=76,
			// gap=6, weapon width=124, height=57. Correct for display aspect.
			const auto res = g_Renderer.GetScreenResolution();
			if (res.x <= 0 || res.y <= 0)
				return;
			const float scale = std::min((float)res.x / 1280.0f, (float)res.y / 720.0f);
			const float sx = scale * DISPLAY_SPACE_RES.x / (float)res.x;
			const float sy = scale * DISPLAY_SPACE_RES.y / (float)res.y;
			const float alpha = std::clamp((float)weaponHud.Life / WEAPON_FADE, 0.0f, 1.0f);
			const auto color = Color(1.0f, 1.0f, 1.0f, alpha);
			constexpr int flags = (int)PrintStringFlags::Center |
				(int)PrintStringFlags::VerticalCenter | (int)PrintStringFlags::Outline;
			// ASCII INF until the original infinity sprite is installed.
			const auto ammo = weaponHud.Infinite ? std::string("INF") : std::to_string(weaponHud.AmmoCount);
			g_Renderer.AddString(ammo, Vector2(62.0f * sx, 92.5f * sy), color, 0.65f, flags);
			g_Renderer.AddString("|", Vector2(102.5f * sx, 92.5f * sy), color, 0.65f, flags);
			g_Renderer.AddString(label, Vector2(168.0f * sx, 92.5f * sy), color, 0.52f, flags);
		}
	}

	bool HudController::CanDrawHud() const
	{
		// Avoid drawing in title level and during cutscenes.
		return (CurrentLevel != 0 && (CinematicBarsDestinationHeight == 0 || CinematicBarsHeight > CinematicBarsDestinationHeight));
	}

	void HudController::Update(const ItemInfo& playerItem)
	{
		// Delay pickup summary update until HUD is available again to avoid
		// lack of consequential indication, e.g. after flyby triggered by a pickup.
		if (CanDrawHud())
			PickupSummary.Update();

		InteractionHighlighter.Update();
		TargetHighlighter.Update(playerItem);
		Speedometer.Update();
		StatusBars.Update(playerItem);
		if (CanDrawHud())
			UpdateWeaponHud(playerItem);
		else
			weaponHud = {};
	}

	void HudController::Draw2D(const ItemInfo& playerItem) const
	{
		if (!CanDrawHud())
			return;

		InteractionHighlighter.Draw();
		TargetHighlighter.Draw();
		Speedometer.Draw();
		StatusBars.Draw(playerItem);
		DrawWeaponHud(playerItem);
	}

	void HudController::Draw3D()
	{
		if (!CanDrawHud())
			return;

		PickupSummary.Draw();
	}

	void HudController::Clear()
	{
		InteractionHighlighter.Clear();
		TargetHighlighter.Clear();
		Speedometer.Clear();
		PickupSummary.Clear();
		StatusBars.Clear();
		weaponHud = {};
	}
}
