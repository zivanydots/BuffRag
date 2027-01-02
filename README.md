# Buff Rag

**One-button buffing for all WoW Forever classes.** Buff Rag puts clickable buffs, bag items and optional combat abilities beside your Blizzard unit frames. Settings are saved per character.

[Download on CurseForge](https://www.curseforge.com/wow/addons/buffrag) · [GitHub releases](https://github.com/zivanydots/BuffRag/releases)

![Warlock buffs, stone creation icons and a bag item beside the player frame](BuffRag%20v0.2.35%20Screenshots/buff-icons-on-player-frame.png)

## Get started

1. Install with CurseForge, or extract the release ZIP so `BuffRag.toc` is in `Interface/AddOns/BuffRag` under your WoW Forever installation. Restart the game after a manual install.
2. Open Buff Rag outside combat with `/brag`, the **BR** minimap icon, or **Options → AddOns → Buff Rag → Open Options**.
3. Configure your rows and click **Save**. The title-bar arrow collapses or expands the window. The cog below it opens the separate **Global Settings** window. Middle-click the minimap icon to hide it, or restore it under **Global Settings → General**.

The main window silently remembers its size and position when you close it. Moving or resizing it does not enable **Save**. Floating windows also remember where you last placed them.

If Buff Rag warns about FelBot, disable FelBot in WoW's AddOns list and reload.

## Buff Mode

Enable the buffs you want, choose which frames show each icon, and drag rows or use the arrows to set the order. A buff supplied by another player also clears its missing-buff icon. Unlearned abilities are greyed out.

**Match buff rank to level** is on by default under **Global Settings → Buff Mode**. On Party, Raid, Target and Focus frames, the icon and queue use the highest rank you know that the other player can receive. A badge such as **R2** means Buff Rag selected a lower rank. If no rank fits, Buff Rag skips that buff. Group spells use the level of the player whose frame you click. When the game hides a player's level, Buff Rag keeps the usual highest learned rank. Your own buffs and Combat Mode assignments stay unchanged.

Under **Global Settings → General → Self buffs while grouped**, choose **Self frame only**, **My group frame only** or **Both frames**. If your party or raid has no visible frame for you, the icons stay on Self. Combat Mode actions, frame clicks and keybindings keep their existing assignments.

- **Add to queue** includes a buff or item in the order shown. Middle-click a friendly frame or left-click its queue icon to use the next eligible entry. For self-only buffs, adding one to the queue also selects **Self**. Clear the queue box to change Self independently.
- **Find Herbs**, **Find Minerals** and **Find Fish** appear in Buff Mode once learned. Check **Self** for a manual icon or **Add to queue** to include a tracker in your buff order. If no gathering tracker is active, the queue uses the first one you selected. You can switch manually without the queue switching you back.
- Dwarves can also enable **Find Treasure** on Self or add it to the queue. It works alongside your gathering tracker.
- **Reapply early** can return an active buff to Buff Mode before it expires. Choose Off or 1–5 minutes for each eligible spell. The icon can then be clicked or used by its queue.
- **Collapse queued icons** is on by default under **Global Settings → Buff Mode**. When a frame exceeds its limit, Bag Items combine into one bag icon first. If more space is needed, a numbered icon runs the normal queue. Manual spell buttons stay visible. In **Configure Frame Icons → Buff Mode**, **Allow two rows** doubles the limit. With five icons per row, grouping starts when you have more than ten icons.
- On the **Bag Items** row, **Show in Buff Mode** turns the whole group on or off outside combat. **One icon** combines the items even when the frame has room. Left-click the bag icon for the next queued item. Right-click for a list of available items, including manual ones, and choose one to use on that frame's unit. The number on the icon shows how many items are available.
- **Manual casting** works by clicking an available icon. Leave the queue boxes clear for actions you only want to use this way.
- **Self-buff queue keybind** applies the next queued buff or item to you. Click **Add to queue** or the key underneath it on either Buff Mode or Bag Items to open the same settings. If a key is in use, Buff Rag names the current action. Release the key and press it again to confirm, then click **Save**. Esc cancels. Temporary shortcuts controlled by another addon must be changed in that addon.

Under **In combat, cast on Self**, choose one spell for that key while Combat Mode is enabled. The key uses the rank on the first matching Self button. If there isn't one, Buff Rag adds a button at the highest learned rank. Choose **None** to leave the key inactive in combat. The queue resumes after combat. The **Queue key in combat** link on Buff Mode shows the current choice.

On a Shaman, **Lightning Shield** and **Water Shield** show charges in the lower-right corner. The last charge turns amber and the button brightens. A gentle glow prompts you to recast when the shield is known to be missing. If WoW restricts aura data, Buff Rag asks the client to draw the charge count directly.

Frame clicks check the recipient's range when you click. The queue prefers ready actions, and WoW reports missing mana or reagents if it attempts a blocked spell.

A Paladin can leave several blessings out of the queue and click a different blessing on each raid frame. A Rogue can choose which hand to poison. A Warlock can queue creation and application of a weapon stone, or tick **Keep in bag** for Soulstone and apply it manually.

Mages can tick **Keep in bag** separately for **Mana Ruby**, **Mana Citrine**, **Mana Jade** and **Mana Agate**. Buff Mode offers to conjure each missing gem and never consumes one. Leave **Queue** checked to create them in list order, or clear it to conjure a gem manually from its icon.

For **Soulstone in combat**, enable Combat Mode and check the desired frames on the Soulstone row in Buff Mode. If you enter combat with a usable stone, each eligible friendly frame without the buff gets one Soulstone button at the end of its row. The button stays in place through combat with the usual cast feedback and cooldown. Buff Rag checks readiness again after combat. You can leave Soulstone out of Bag Items.

Warlocks can enable **Demonic Sacrifice** on Self in Buff Mode. If the buff is missing, a dim icon reminds you to summon a demon. Once a demon is alive, the icon becomes clickable and joins the queue if selected. Casting consumes the demon and hides the icon until the buff expires.

![Buff Mode showing Warlock buff order, frame selection and Keep in bag](BuffRag%20v0.2.35%20Screenshots/buff-mode-order-and-targets.png)

## Bag Items

Under **Enable for frame**, choose which frames show each item. For self-only items such as healing potions and Healthstones, only **Self** is available. You can turn Self off, and the other four checkboxes stay dimmed. Bandages can still be assigned to friendly frames.

Drag a usable item from your bags onto **Bag Items**. Tick **Enabled**, choose **Buff Mode**, **Combat Mode** or both, then choose the frames. Combat items are always manual. Clear **Combat Mode** to make an eligible item available to the buff queue. Move the **Bag Items** row in Buff Mode to choose where those items enter the buff order. The cog opens item options and a **Keybindings** tab with a shortcut for each enabled target. Party and Raid shortcuts use the unit frame under your mouse. Buff Mode item icons show cooldowns after use.

Newly added weapon oils, poisons, sharpening stones, weightstones and usable Warlock stones default to **Main-hand weapon**. Change the selected hand in item options if needed. Existing item choices are preserved.

If you try to buff your fishing pole, Buff Rag gives you a private raid warning and a chat reminder. Both share a five-second cooldown. You can still apply the buff if WoW allows it.

Adding a fishing lure to **Bag Items** selects **Fishing pole** and leaves **Queue** off. With automatic detection, the lure appears on Self when you have a pole equipped and no active lure. Permanent fishing line stays manual.

To position combat items, move the **Bag Items** row under **Additional buttons** on the relevant Combat Mode frame tab. You can keep a bandage available on friendly frames in both modes or add an Iron Grenade for PvP.

![Bag Items list showing item targets and mode options](BuffRag%20v0.2.35%20Screenshots/bag-items-list.png)

<details>
<summary>See combat item options</summary>

![Scroll of Spirit combat item options showing targeting and dispel reminders](BuffRag%20v0.2.35%20Screenshots/bag-item-combat-options-scroll-of-spirit.png)

</details>

## Combat Mode and Post-combat

Combat Mode starts enabled on new profiles with no spells, items or mouse actions assigned. Existing profiles keep their setting. You can turn Combat Mode on or off under **Global Settings → Combat Mode**.

Select Self, Party, Raid, Target or Focus, or click a unit frame while the Combat Mode tab is open. Target and Focus have separate Friendly and Enemy profiles. Choose how many mouse buttons to configure, from two through six. Assign an action or spell rank to Shift, Ctrl and Alt with each button. **Unassigned** keeps the frame's ordinary click behavior. A chosen rank shows its number on the modifier icon by default. You can turn that label off in its assignment menu.

Combat Mode also works in duels. An attackable duel opponent uses the Enemy profile for Target and Focus.

If the separate Trink addon is enabled, an equipped on-use trinket with a supported self cleanse or control break gets a manual icon beside your self frame. Trink must have the trinket in an enabled rule or a saved default. Buff Rag prepares the icon before combat, even when its Combat Mode is off. Typed cleanses appear after combat when a matching debuff remains. Control breakers stay available as manual buttons. Neither addon activates a trinket automatically.

**Luffa** removes a Bleed on land. While swimming or submerged, it also removes Poison and Disease. With Trink enabled, a blue pulse on your Self frame means water can help with a Poison or Disease you already have.

- **In your bags**, Luffa shows the reminder when it's ready. The button has no action until Trink equips Luffa. In combat, the reminder is visual only. Trink can equip after combat if the debuff will last past the equip delay.
- **Equipped**, Luffa keeps its normal countdown. A water reminder that starts during cooldown continues until you enter water or the debuff clears. Click the button when Luffa is ready to cleanse. A Bleed alone uses the ordinary button without a water reminder.

![Combat Mode overview with casting, bag item, preview and dispel examples](BuffRag%20v0.2.35%20Screenshots/combat-mode-disabled-overview.png)

- Use **Copy from...** to copy settings and order for abilities shared with another profile. Friendly profiles copy from each other, and Enemy Target and Enemy Focus copy from each other. Keybinds stay with their original frame.
- Assign **SHIFT**, **CTRL** or **ALT** in the click grid for that frame. Hold an assigned modifier and hover the unit frame to see the spell. It fills the portrait on Self, Target, Focus and standard Party frames. Raid-style Party and Raid frames use the configured modifier position. Click the assigned mouse button on the frame to cast it.
- Under **Additional buttons**, tick **Enabled** to add a spell to the selected frame. The list scrolls to the new button at the end of the enabled group. Drag or use the arrows to reorder enabled buttons. Search and filters leave **Frame clicks** visible.
- Select single-rank abilities directly by name. For spells with multiple ranks, **Highest** uses the highest rank you know. Choose a fixed **Rank** or add another rank as a separate button. Tick **Show rank** to display the rank on the icon. Spells assigned to frame clicks are also available here. Friendly frames include Buff Mode abilities. Enemy Target and Focus offer harmful spells.
- On Friendly and Enemy **Target** and **Focus**, click **Set key** and press a key or combination such as **SHIFT+4**. If WoW already uses the shortcut, Buff Rag warns you. Enter the shortcut again to confirm the change, then click **Save** to apply it. Right-click an assigned key to clear it.
- SHIFT, CTRL and ALT frame actions work in both modes. Tick **Buff Mode** beside an extra button to show it outside combat too, for example a Mage's Polymorph or a Warlock's Fear. Target and Focus buttons keep their assigned keys. Regular buffs already have their own frame and queue settings on the **Buff Mode** tab.
- Creature-specific actions hide in Buff Mode and dim during combat when the selected creature type is incompatible. For example, both Banish and Subjugate Demon show on a demon, and only Banish shows on an elemental. If WoW restricts the creature type, the action keeps its usual appearance.
- In combat, dispels with **Dispel reminders** enabled use half your **Combat icon opacity** when there is nothing to remove. A matching effect adds its symbol and restores your configured opacity within range. For example, at 80% the icon switches between 40% and 80%. Out-of-range icons stay at 40% in this example.
- The spell selected for the queue key and other Buff Mode spells on combat buttons also dim by half while their buff is active on the recipient. They brighten when the buff needs refreshing. A group buff or a different rank can cover the same effect. Range and buff dimming never stack.
- Friendly cleanses look for harmful effects and enemy purges look for beneficial effects. This applies to player and pet abilities, including a Hunter's **Tranquilizing Shot** for Enrage.
- Outside combat, a clickable cure appears on **Self** when you have a debuff it can remove. You can use it even with Combat Mode off or ordinary Self buffs on your group frame. The button stays out of the buff queue and disappears when the debuff clears.
- Druids, Mages, Paladins, Priests and Shamans get their learned direct cures. Warlocks get **Devour Magic** while a living Felhunter has the spell. Buff Rag prefers an upgraded cure such as **Abolish Poison** over **Cure Poison** and respects your selected rank. If a visible button already covers the debuff, Buff Rag reuses it. **Stoneform** and **Shatter Curse** can fill gaps when learned.
- To show a cure on other frames, enable the spell on the desired frame in **Combat Mode**. Leave **Buff Mode** unchecked to see it outside combat only for matching debuffs. **Dispel reminders** are on by default. Clear that checkbox on the spell row to turn reminders off for the selected frame. On Self you can change this even without enabling a permanent button.
- To set up resurrection, enable its **Dead only** row for Party, Raid, Friendly Target or Friendly Focus. It appears when that unit is dead. Druid Rebirth can also appear during combat.
- **Show cast result** in Global Settings → Combat Mode adds a green tick for a completed cast or a red cross for a failed or interrupted cast. Both marks fade over one global cooldown. **Show cast countdown** adds a countdown during a cast, including pushback updates. On the Self frame, the countdown and result mark use a neutral badge in the character level circle's position while the spell icon fills the portrait. Turn off the countdown separately if you prefer the result marks alone.
- **Cooldown numbers** stay the same size as the timer counts down. From 100 seconds, cooldowns display in whole minutes rounded up, then hours or days for longer timers. Below 100 seconds, the icon shows seconds, so a minute and five seconds reads **65**.

If a modifier assigned to another player's frame is also WoW's **Self Cast Key**, WoW may cast that spell on you instead. Buff Rag warns you about this conflict whenever you open its settings while it remains unresolved. Choose **Disable Self Cast Key** in the warning, or open **WoW Options → Gameplay → Combat** and set **Self Cast Key** to **None**. **Auto Self Cast** can remain enabled.

For example, assign a pet interrupt to CTRL on Enemy Target, bind Fear to a key so it is ready before the pull, or put a Priest's most-used heals on raid-frame modifiers.

![Enemy Target Combat Mode profile with Fear bound to 4 and Spell Lock set to Icon only](BuffRag%20v0.2.35%20Screenshots/combat-mode-enemy-target-keybinds.png)

<details>
<summary>See Global Settings and cast-result examples</summary>

![Global Settings for Combat Mode, showing cast feedback examples and icon opacity](BuffRag%20v0.2.35%20Screenshots/global-settings-combat-mode.png)

</details>

## Place your icons

Click **Configure Frame Icons** and drag a preview row to position it. Clicking a frame or dragging its icons selects that frame's tab. Preview icons follow the frame's scale. To reverse the growth direction, drag the leading icon past the frame edge and the row's centre at least 19 pixels past the midpoint. Fine-tune **Anchor**, **Grow direction** and **Icon size** in the window.

Each frame has its own wrapping settings. **Icons per row** defaults to six. Set it to **Off** for a single continuous row. **Allow two rows** sets the Buff Mode grouping limit to twice the row size. The preview shows that limit as you adjust it. **Second row position** places the next row above, below or centred around the first. Use the Standard or Raid Style preview for Party frames.

When Combat Mode is enabled, use the switch at the top to change previews. Hover over a blue icon to see **Buff mode icon layout** or an orange icon to see **Combat mode icon layout**. A row can contain both colours when a combat action is also enabled in Buff Mode.

Shift, Ctrl and Alt previews appear on every member of the selected group. On Self, Target, Focus and standard Party frames, they cycle over the portrait and scale with it. On Raid and Raid Style Party frames, hover over a modifier to open **Frame modifier icon layout**. Choose **Separate** to move each modifier independently, **Row** to line them up or **Stack** to cycle through them in one spot. Dragging on any member updates the whole group. Buff Mode and Combat Mode share these positions.

During normal play, hold a modifier over a frame to see its assigned action.

Click **Save** to keep your placement. **Revert changes** undoes this editing session. **Restore defaults** restores the original icon layouts for all frames and modes.

![Configure Frame Icons showing blue Buff Mode previews on four standard Party frames](BuffRag%20v0.2.35%20Screenshots/configure-frame-icons-standard-party-buff-preview.png)

<details>
<summary>See the orange Combat Mode preview</summary>

![Configure Frame Icons showing orange Combat Mode icons next to the player and target frames](BuffRag%20v0.2.35%20Screenshots/configure-frame-icons-target-combat-preview.png)

</details>

## PvP diminishing returns

Enable **Track diminishing returns (DR)** in **Global Settings → DR** to see reset timers for supported crowd control on hostile targets. A `~` marks an estimated reset time. **Estimate from unconfirmed casts** is available for supported targeted spells such as Fear, Sap and Polymorph. Readable effects from you or your pet can refine the countdown. Area effects such as Psychic Scream need a readable aura before Buff Rag can estimate their timer. Matched immune casts leave the existing countdown running. Use `/brag debug dr` to see the abilities supported for your class.

Open **Configure Frame Icons → DR** to enable Target, Focus and enemy Nameplate DR displays separately. Each tab has its own visibility checkbox, icon size and placement. The DR tab uses a compact layout without icon wrapping controls. Green icons show each enabled display in the preview. Use **DR icon opacity** in Global Settings to adjust the live icons.

## Get help

Click **?** beside the collapse arrow and open **Debug Commands**. Use `/brag debug cast` after an unconfirmed cast. For a slowdown, run `/brag debug perf start`, reproduce the issue, then run `/brag debug perf print` outside combat to stop recording and copy the report. To diagnose modifier hover behavior, run `/brag debug hover start [self|party|raid|target|focus]` before testing, then `/brag debug hover print` outside combat for a copyable trace.

Buff Rag works with Blizzard unit frames. If an icon is missing, check the row is enabled for the selected frame and that you have the spell, pet or item available.

By **Zivany Dots**. [Licence](BuffRag/LICENSE) · [Third-party notices](BuffRag/THIRD-PARTY-NOTICES.md)
