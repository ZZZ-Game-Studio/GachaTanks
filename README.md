# 氪金坦克 · Gacha Tanks

**ZZZ 工作室 + 欧比图**

看风向、调仰角，一炮把对面的山头削平。单人实时闯关，双人同机轮流开炮。打不过就氪，反正不要钱。

用 [Godot 4.7.2](https://godotengine.org/) 导入 [project.godot](project.godot)，按 `F5` 开玩。

## 创意工坊

从首页进入 **社区创作室**。点「载入示例」→「开始试战」就能玩《雾港夜航》，也可以点「导入作品包」→「选择 JSON 文件」，挑一份 [示例作品](Examples) 来改。

<p>
  <img src=".agents/skills/gacha-tanks-creator/examples/port.gif" height="140" alt="灯塔夜景">
  <img src=".agents/skills/gacha-tanks-creator/examples/lantern.gif" height="140" alt="双闪浮标弹体">
  <img src=".agents/skills/gacha-tanks-creator/examples/crane.gif" height="140" alt="拆船厂三号吊机">
  <img src=".agents/skills/gacha-tanks-creator/examples/card.gif" height="140" alt="值夜签到簿卡背">
</p>

| 想做什么 | 从这里开始 |
| --- | --- |
| 改一发炮弹 | 导入 [潮声弹](Examples/ammo-潮声弹.json)，点「另存一份」，把爆破半径从 14 调到 22，再点「开始试战」。 |
| 设计一条无尽路线 | 导入 [替我守一班](Examples/run-替我守一班.json)。用救火水龙灌满弹坑，换双闪浮标打连锁。试着把第二关画成深谷，再把自制强化放进路线的强化池。 |
| 做自己的卡池 | 导入 [值夜签到簿](Examples/pool-值夜签到簿.json)，把自创机师排在首位，设好主推概率，点「卡池试抽」。试抽不消耗招募券。 |

**换素材**　点素材栏的「选图 / GIF」或「预览」→「从设备选择图片」→「应用素材」。背景、车体、弹体和卡背都支持 PNG、JPEG、静态 WebP 和 GIF，留空可用默认素材。

**分享作品**　选中路线或卡池，点「导出作品」。用到的自定义内容和图片会一起打进 JSON，小作品也能直接发分享码。朋友导入后会得到独立副本。

## 用 Skill 做作品

让支持 Skill 的助手读取 [gacha-tanks-creator](.agents/skills/gacha-tanks-creator/SKILL.md)，试试这句话。

> 把《替我守一班》的第二关改成冰原伏击，保留原来的动图。检查完给我一份能直接导入的 JSON。

也可以自己改 [设计稿](.agents/skills/gacha-tanks-creator/examples/night-shift.source.json)。准备好 Python 3.10 或更新版本，在项目根目录用 Bash 运行以下命令。生成的 `route.json` 和 `project.godot` 在同一目录，可直接导入。

```sh
cd .agents/skills/gacha-tanks-creator
python3 scripts/kit.py build examples/night-shift.source.json --root "@shift" \
  --asset "@beacon.body=examples/lantern.gif" \
  --asset "@tower.backdrop=examples/port.gif" \
  --asset "@barge.portrait=examples/crane.gif" -o ../../../route.json
python3 scripts/kit.py lint ../../../route.json
```

## 许可与免责声明

本项目采用 [MIT 许可](LICENSE)。[字体](assets/type/OFL.txt)和 [Godot 引擎](https://godotengine.org/license/)各有独立许可。部分内容由生成式 AI 辅助制作。分享作品前请确认素材授权并清除图片中的个人信息。

游戏内充值不涉及真实支付，游戏道具不可兑现。本项目按原样提供，不对代码、素材或运行结果作任何明示或默示的保证。在法律允许的范围内，作者和版权人不承担因使用本项目产生的责任。
