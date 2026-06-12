# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Godot 4.6 俯视角类 PoE 风格动作角色扮演游戏。Viewport 320×180，stretch 模式渲染。

## 启动 & 运行

```bash
# 在 Godot 4.6 编辑器中打开项目根目录即可
# 主场景: map/level1.tscn
```

- 游戏没有单独的构建脚本；在 Godot 编辑器中打开 `project.godot` 所在目录即可运行
- 无自动化测试

## 操作

- **右键（鼠标）**：移动至鼠标位置
- **Q**：释放技能槽1（七伤破）
- **W / E / R**：技能槽 2/3/4（暂无技能绑定）

## 代码架构

### 角色体系

```
CharacterBody2D (Character / script/character.gd)
 ├─ StatsComponent       — 属性资源引用+最终值计算+当前值维护
 ├─ ModifierComponent    — FLAT/INCREASE/MORE/OVERRIDE 修饰器管理
 ├─ DefenseComponent     — 伤害管道：闪避→躲避→格挡→转换→减免→MoM→护盾→扣血
 ├─ ChargeComponent      — 耐力球/狂怒球/暴击球获取、消耗、效果
 ├─ ExperienceComponent  — 经验值+等级（User 子类独有）
 └─ StateMachine         — 状态机控制器
      ├─ IdleState       — 待机，响应右键移动+技能快捷键
      ├─ MoveState       — 点击移动
      ├─ SkillState      — 施法定身+倒计时
      ├─ StunState       — 眩晕
      └─ DeadState       — 死亡
```

- `Character`（`script/character.gd`）是所有角色的基类，`class_name Character`
- `User`（`script/player.gd`）是玩家类，`class_name User`，继承 Character
- `Warrior`（`player/warrior/warrior.gd`）是具体玩家子类，继承 User，处理动画

### 属性系统

```
StatsResource（基础属性，.tres 资源文件）
     ↓  +  Modifier（天赋/装备/词缀修正器）
     ↓  应用公式： (base + ΣFLAT) × (1 + ΣINCREASE) × ΠMORE
     ↓  支持 OVERRIDE（直接覆盖）
StatsComponent.final_life/final_armour/...（最终计算值）
```

修正器类型枚举 `Modifier.ModifierType`：`FLAT` | `INCREASE` | `MORE` | `OVERRIDE`

### 防御管道（DefenseComponent）

1. 闪避判定（仅对攻击）
2. 躲避判定（攻击/法术分别判定，上限 75%）
3. 格挡判定（上限 75%）
4. 伤害转换（物理→闪电/冰霜/火焰/混沌）
5. 抗性减免 + 护甲减免 + 耐力球 + 额外减伤（上限 90%）
6. 法术压制（50%减半）
7. 护体减伤
8. Mind over Matter（魔力分担）
9. 能量护盾吸收
10. 最终扣血

### 技能系统

- 技能 = `Resource`（`SkillBase.gd`），不是 Node
- 每个技能实例存储在 `User._skill_instances[slot]`（slot 0-8）
- 技能通过 `execute(caster: User)` 方法释放，由 `SkillState` 调用
- `SkillSlot` 3×3 UI 网格显示在右下角

**已有的技能：**
- `Boneshatter`（`skill/boneshatter/boneshatter.gd`）：七伤破，近战物理伤害，生成 `BoneshatterSwing` 场景（Area2D 判定 + 动画 + 0.15s 自动清除）

### UI 系统（全部代码生成，无 tscn 场景）

```
CanvasLayer (HUD / script/ui/HUD.gd)
 ├─ Orb (HP)         — 左上角，径向填充红球
 ├─ Orb (Mana)       — HP 下方，蓝球
 ├─ Label (等级)     — HP 右方
 ├─ XpBar            — 底部，经验进度条
 └─ SkillBar         — 右下 3×3 技能格
      └─ SkillSlot × 9 — 每个格子可以显示图标+冷却遮罩
```

HUD 在 `User._init_hud()` 中动态创建，添加到 `get_tree().current_scene`。

### 经验系统

- PoE 风格 1-100 级经验表，每级 1 点天赋点
- `ExperienceComponent` 挂载在 User 节点下
- 信号：`xp_changed(current, needed)` / `leveled_up(new_level, points)`

### 充能球

- 三种充能球：耐力球（物理减免+抗性）、狂怒球（攻速+施法速度+更多伤害）、暴击球（暴击率）
- 通过 `ChargeComponent` 管理获取/消耗/持续时间
- 效果通过 `Modifier` 系统动态添加/移除

## 目录结构

```
trigger/
 ├── asset/                  # 素材 (图标、精灵表)
 ├── enemy/                  # 敌人（目录为空，尚未实现）
 ├── global/                 # 全局组件（mini_hp_bar）
 ├── map/                    # 地图场景
 │   └── level1.tscn         # 主场景
 ├── player/
 │   ├── warrior/            # 战士玩家（场景+脚本+sprite+stats）
 │   └── life/               # 生命条 UI（未集成到当前版本）
 ├── script/
 │   ├── state/              # 状态机各状态
 │   ├── ui/                 # HUD 组件（纯代码 UI）
 │   ├── character.gd        # 角色基类
 │   ├── player.gd           # 玩家类 (User)
 │   ├── Stats*.gd           # 属性组件
 │   ├── DefenseComponent.gd # 防御管道
 │   ├── ChargeComponent.gd  # 充能球系统
 │   └── Modifier*.gd        # 修正器系统
 ├── skill/
 │   ├── boneshatter/        # 七伤破技能（脚本+挥击场景）
 │   ├── SkillBase.gd        # 技能资源基类
 │   └── SkillState.gd       # 施法状态（状态机中的 skill 状态）
 └── project.godot
```

## 命名约定

- 文件名：蛇形 `snake_case.gd`（Godot 默认）
- `class_name`：帕斯卡 `PascalCase`（已有少量用纯小写，逐渐迁移中）
- 信号：`snake_case` 命名
- 导出变量：`@export var` 优先使用类型注解

## 已知注意事项

- 目前 `enemy/` 目录为空——敌人 AI 尚未实现
- 所有伤害是即时计算，不支持 DOT/HOT 持续效果框架
- `player/life/life.gd` 和 `.tscn` 是废弃/未完成的独立生命条 UI，未使用
- 技能快捷键只绑定了 Q（技能 1），W/E/R 未绑定实际技能
