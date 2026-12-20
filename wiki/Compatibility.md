# Action bar compatibility

AHOS discovers named buttons, reads their binding commands, draws child overlays
and suppresses the native hotkey label while those overlays are active. It does
not replace secure clicks, paging, override bindings or the provider's event code.
Bars that reuse Blizzard buttons keep their Blizzard identity in per-bar settings.

## Sources checked on 13 November 2026

| Provider | Owning source | Integration |
| --- | --- | --- |
| MelloUI | [OwnActionBars / OwnSpecialBars, revision 235d63e](https://github.com/MelloCro/MelloUI/tree/235d63e35b5c37120f2efe57104860e12a3a6a78/Modules) | Eight action bars; commandName before CLICK :Keybind; own pet and stance buttons. |
| EllesmereUI / standalone Action Bars | [Secure button creation and slot map](https://github.com/EllesmereGaming/EllesmereUI/blob/main/EllesmereUIActionBars/EUI_ActionBars_Secure.lua), [bar commands](https://github.com/EllesmereGaming/EllesmereUI/blob/main/EllesmereUIActionBars/EUI_ActionBars_Bars.lua) | EABButton action-slot indices; ten bars including custom pages 2 and 10; commandName. Pet/stance reuse Blizzard buttons. |
| SpartanUI | [9.0.4 native bars](https://github.com/spartanui-wow/SpartanUI/blob/9.0.4/Modules/ActionBars/ActionBar.lua) | SUI_ActionBar buttons, LibActionButton keyBoundTarget and CLICK :Keybind. Pet/stance reuse Blizzard buttons. Older Bartender mode uses the existing BT4 integration. |
| DaylightUI | [Buttons](https://github.com/dayightt/DaylightUI/blob/main/DaylightUI_ActionBars/Buttons.lua), [keys](https://github.com/dayightt/DaylightUI/blob/main/DaylightUI_ActionBars/Keys.lua), [small bars](https://github.com/dayightt/DaylightUI/blob/main/DaylightUI_ActionBars/Small.lua) | DaylightUIBar1-8 buttons and commandName; pet/stance reuse Blizzard buttons. |
| ForeverUI, Solindius | [Published 1.0.19](https://www.curseforge.com/wow/addons/foreverui/files/9584976), Modules/ActionBars/ActionBars.lua and PetBar.lua | ForeverUIbar1-8 buttons; CLICK :LeftButton before fuiGameCommand. Own pet buttons use BONUSACTIONBUTTON and a lower-case hotkey field. Pet action attributes are pet slots, never player action slots. |
| NDui | [Published Classic-0.0.10-forever](https://www.curseforge.com/wow/addons/ndui-classic/files/9509899), Modules/ActionBar/Bars/Bars.lua | Eight NDui_ActionBar bars using LibActionButton and keyBoundTarget. Also discovers older Classic NDui_ActionBarX buttons. Pet/stance reuse Blizzard buttons. The Forever package differs substantially from the repository's master branch. |
| GW2 UI | [Modern action bars](https://github.com/Mortalknight/GW2_UI/blob/master/Games/Modern/Actionbar/actionbars.lua) | Reused Blizzard buttons; provider detection and compatibility note. No invented GW2 button namespace. |
| ElvUI | [ActionBars](https://github.com/tukui-org/ElvUI/blob/main/ElvUI/Game/Shared/Modules/ActionBars/ActionBars.lua), [PetBar](https://github.com/tukui-org/ElvUI/blob/main/ElvUI/Game/Shared/Modules/ActionBars/PetBar.lua) | ElvUI_Bar buttons and LibActionButton keyBoundTarget. Pet/stance reuse Blizzard buttons. Enabled by default; an explicit saved forceOverlaysWithElvUI=false is respected. |

## Sources checked on 20 December 2026

| Provider | Release inspected | Integration |
| --- | --- | --- |
| FlareUI | [7.3.13](https://www.curseforge.com/wow/addons/flareui/files/10390709) | Eight FlareUI_ActionBar bars with LibActionButton binding targets. Its pet, stance and possess bars reparent the original Blizzard buttons, which keep their Blizzard settings. |
| DefaultUI++ | [0.8.7](https://www.curseforge.com/wow/addons/defaultui/files/10435982) | Eight standard action bars, eight possible custom bar IDs, pet, stance and vehicle exit. Custom bars use the button's :Keybind command, independent of the action currently on the button. |
| Omni by 0xgle | [1.1.56](https://www.curseforge.com/wow/addons/omni-by-0xgle/files/10421810) | Five OxgleOmniAB_bar action bars, the button's bind command, lowercase hotkey and UpdateHotkey. Blizzard mode and reparented pet and stance buttons use Blizzard discovery. |
| AscendUI | [4.40.0](https://www.curseforge.com/wow/addons/ascendui/files/9845669) | AscendPetButton uses pet commands. Main bars reuse Blizzard buttons. AHOS draws overlays for both and can hide each entire key badge, preserving its original contents and opacity. |
| TottUI | [1.0.4](https://www.curseforge.com/wow/addons/tottui/files/10431661) | Eight TottUI_ActionBar bars with LibActionButton targets, plus dedicated pet and stance buttons. |
| PleebUI | [2.0.7](https://www.curseforge.com/wow/addons/pleebui/files/10187932) | Twelve PUI_ActionButton bars, including the dedicated binding commands for bars 9–12, plus pet and stance. |

ForeverForge UI's regular action bars reuse Blizzard buttons and use the standard AHOS integration.

## Verification limits

Tools/TestCompatibility.lua runs source-shaped fixtures for every new provider
against each client TOC. It covers discovery after login, bindings while the main
bar shows another action page, rebinding, second bindings, per-bar identity, native
redraw suppression, inherited visibility and disable cleanup. It also exercises
EUI's extra/custom bars, NDui's eighth bar, ForeverUI's pet-slot distinction and
ElvUI's saved opt-out.

These are offline tests, not execution of the complete UI addons. Live validation
is still required for login and /reload (including in combat), form/stance and
vehicle paging, mouse and secure key clicks, fading, skin placement, Edit Mode and
BugSack/taint. ForeverUI's totem spell/utility buttons and cooldown-manager widgets
are outside this action/pet/stance integration.
