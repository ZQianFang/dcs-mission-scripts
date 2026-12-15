<img width="3838" height="1010" alt="image" src="https://github.com/user-attachments/assets/144a5ac2-6096-4757-99ef-6c1f4d8f47d6" /># dcs-mission-scripts
新手向的 DCS World 任务脚本，简单实用、易于上手。 | Beginner-friendly DCS mission scripts — simple, lightweight, and easy to pick up.

# DCS World 高加索简易起降任务脚本

> DCS World Caucasus Simple Takeoff & Landing Mission Script

新手向的 DCS World 任务脚本：从起飞机场起飞，飞到库塔伊西机场降落，根据机体损伤和接地下降率自动评分。

## 功能

- 自动识别起飞机场（矿水城、塞纳基、科布列季、巴统 等）
- 起飞后自动提示
- 进入库塔伊西附近的 `bQUAN` 区域并落地后自动计分
- 评分依据：机体损伤和接地下降率（阈值 3.0 m/s ≈ 591 fpm）
- 落地后需保持 5 秒才判定，弹跳会重新计时

## 环境要求

- DCS World 2.9.x（已验证 2.9.33）
- 高加索地图
- 任务里建一个**圆形触发器区域**，命名 `bQUAN`，放在库塔伊西机场附近

## 使用方法

1. 在任务编辑器里放置玩家飞机（可从矿水城或塞纳基等机场起飞）
2. 左侧「触发器」→ 新建
   - 类型：`ONCE`
   - 条件：`MISSION START`
   - 动作：`DO SCRIPT FILE` → 选择 `takeoff_and_landing.lua`
3. 保存任务，开始飞行
4. 起飞后飞往库塔伊西，并在 `bQUAN` 区域内降落

## 参数配置

参数位于脚本顶部 `CFG`：

| 参数 | 默认值 | 说明 |
| --- | --- | --- |
| `ZONE` | `bQUAN` | 降落判定区域名 |
| `POLL` | `0.1` | 轮询间隔（秒） |
| `AIRBORNE_AGL` | `60` | 超过此离地高度算起飞（米） |
| `LANDED_AGL` | `15` | 低于此离地高度算接地（米） |
| `LANDED_HOLD` | `5.0` | 接地需保持的秒数 |
| `SINK_GOOD` | `3` | 下沉率扣分阈值（m/s） |
| `SINK_PENALTY` | `20` | 每超出 1 m/s 扣的分数 |

## 计分规则

- 机体损伤：按剩余血量比例折算（满血 100 分）
- 接地下降率：≤ 3.0 m/s 不扣分；每超出 1 m/s 扣 20 分
- 最终得分 = 机体得分 − 下降率扣分（最低 0）

## 许可

MIT License


---------------------------------------------------------------------分划线/dividing line



# DCS World Caucasus Simple Takeoff & Landing Mission Script

A beginner-friendly DCS World mission script: take off from your departure airfield, fly to Kutaisi, land inside the scoring zone, and get scored on airframe damage and touchdown sink rate.

## Features

- Automatically detects your departure airfield (Mineralnye Vody, Senaki-Kolkhi, Kobuleti, Batumi, etc.)
- On-screen tips at mission start and after takeoff
- Auto-scoring after landing inside the `bQUAN` trigger zone near Kutaisi
- Score based on airframe damage and touchdown sink rate (threshold 3.0 m/s ≈ 591 fpm)
- Landing must be held for 5 seconds; a bounce restarts the timer

## Requirements

- DCS World 2.9.x (tested on 2.9.33)
- Caucasus map
- A circular trigger zone named `bQUAN`, placed near Kutaisi airport

## Usage

1. Place the player aircraft at an airfield (Mineralnye Vody, Senaki-Kolkhi, etc.)
2. In the Mission Editor: **Triggers → New**
   - Type: `ONCE`
   - Condition: `MISSION START`
   - Action: `DO SCRIPT FILE` → select `takeoff_and_landing.lua`
3. Save the mission and fly
4. After takeoff, fly to Kutaisi and land inside the `bQUAN` zone

## Configuration

All parameters are at the top of the script in the `CFG` table:

| Parameter | Default | Description |
| --- | --- | --- |
| `ZONE` | `bQUAN` | Landing scoring zone name |
| `POLL` | `0.1` | Poll interval (seconds) |
| `AIRBORNE_AGL` | `60` | AGL above this counts as airborne (m) |
| `LANDED_AGL` | `15` | AGL below this counts as touchdown (m) |
| `LANDED_HOLD` | `5.0` | Seconds the landing must be held |
| `SINK_GOOD` | `3` | Touchdown sink rate penalty threshold (m/s) |
| `SINK_PENALTY` | `20` | Points deducted per 1 m/s over the threshold |

## Scoring

- **Airframe damage**: based on remaining health ratio (100 = undamaged)
- **Touchdown sink rate**: ≤ 3.0 m/s no penalty; every 1 m/s above deducts 20 points
- **Final score** = airframe score − sink rate penalty (minimum 0)

The 3.0 m/s limit follows GJB 67.4A—2008 land-based aircraft ground load criteria (591 fpm).

## License

MIT License
