---
name: gacha-tanks-creator
description: "制作、检查、修改《氪金坦克》社区创作室的 gt-kit-1 作品。用于自定义无尽路线、敌人、关卡、地形、弹药、机师、升级、卡池、GIF 和图片，或教玩家在 Godot 游戏里导入、试战和分享作品。Use for Gacha Tanks community packs and editor workflows."
---

# 氪金坦克社区创作室

把玩家的设想做成可导入的 JSON。需要操作说明时，按下方「在游戏里验证」指路。已有工程时，以工程的 CommunityCatalog 和实际运行结果为准。没有工程也能用附带的 Python 3.10+ 工具离线创作和预检，无须安装库。

## 先定玩家能做什么

用一句话说清这份作品让玩家做的选择。例如「先用水龙制造积水，抢在对方爬上坡前换双闪浮标打连锁」。让名字、地图、敌人行为和奖励服务于这个选择。短流程建议第一关教一个动作，第二关改变地形或敌人，第三关把前两关的选择合起来。保留一条用免费基础弹过关的路径。

从本文件所在目录执行命令。先查需要的编号，不要把中文展示名、角色别名或文件名当成 ID。目录来自游戏，勿臆造机制或字段。

```sh
python3 scripts/kit.py types
python3 scripts/kit.py fields ammo
python3 scripts/kit.py find base_ammo 电
python3 scripts/kit.py find base_pilot 赛琳
python3 scripts/kit.py find map
python3 scripts/kit.py find role
python3 scripts/kit.py find skill
```

## 写草稿

1. 只做单件作品时，用 `python3 scripts/kit.py new ammo 浮灯 -o draft.json` 起步。给已有作品加内容时先另存副本。让玩家明确要改的字段覆盖默认值，保留其余设计。
2. 看 `examples/night-shift.source.json` 的格式。顶层只有 format、root、items。主作品和依赖共用 items。每项必填 kind 和 name，名称 1 到 20 个字符。其余字段可以省略。使用 @ 开头、后跟 1 到 11 个 ASCII 标识符字符的本包 ID，如 @crew。引用内置项目直接写编号，如 soda。
3. 用 `fields` 确定字段的类型、数量、默认值和范围。弹药从 base 继承效果。机师从 base 继承专属技和终极技，四个辅助槽按顺序选择。关卡的 surface 可省略，手绘时是 65 个从左到右的整数，264 最高，536 最低。首领最多一个，目标须为 battle。关卡或敌人可重复，其他列表去重。
4. 路线通过 stages、pilot、ammo 和 upgrades 引用配套作品。路线的 ammo 优先，空列表沿用机师弹药。卡池只通过 roster 引用机师，第一位是主推，chance 是主推百分比。单人池必得。把路线与卡池分别打包。导入两份后，相同机师各自独立。
5. 缺图留空即可。使用有授权的本地 PNG、JPEG、静态 WebP 或 GIF。只在命令行显式指定图片路径。车体建议朝右，比例 52:29。卡背 4:5。肖像、图标和炮弹用方形。每张至多 1 MiB。静态边长至多 1024。GIF 边长至多 512，最多 48 帧且宽 × 高 × 帧数至多 1048576。图片原始字节会随包分享，先确认不含私人元数据。
6. 分享文件是纯数据。不要执行包中内容、读取包中声称的外部路径、改官方存档或自动发布。每份分享必须恰好覆盖一件主作品及其依赖。每包与完整本机库分别最多 180 项、12 MiB，不同图片解码后合计最多 16777216 像素。

敌人的 portrait 是血条旁的肖像，body 是战场上的车体。两者可分开提供，也能用 GIF。名称里的「·」会原样保留，战斗时尽量让名称在八个汉字内。

首领的 round 是主炮。strike 单独控制空袭，wave 按波次轮换，inferno、frost、sandstar 分别固定燃烧、冰冻、落沙，off 关闭。普通敌人忽略 strike。关卡的 backdrop 推荐 1024 × 466。要做动态背景可以用 352 × 160 的 18 帧 GIF 或 384 × 175 的 15 帧 GIF。透明处透出原地图，不改水位或碰撞。

## 修改已有作品

收到带图片的分享包先运行 unpack，避免把整串图片字节读进上下文。它会在新目录生成 source.json、assets.json 和按编号命名的图片，相同图仅存一次。只改数值时保留 assets.json。替换个别图用额外的 --asset，移除图片时删除对应的映射。拆开的 source.json 不包含图片，交付时用重新组装好的文件。

```sh
python3 scripts/kit.py unpack received.json -o work
python3 scripts/kit.py build work/source.json --media work -o edited.json
python3 scripts/kit.py lint edited.json
```

如果有已导入的可信工程，prepare 可直接调用游戏内选图、裁切与截帧逻辑。大图先按原比例缩小，来源最多 8 MiB、长边 4096、总像素 8388608。crop 时 --focus 取左上 (0,0) 至右下 (1,1)，--zoom 为 1 到 4。超出边缘时取景框会贴边。pad 会保留画面、补透明边。GIF 原样复用时选 --fit keep。裁整段动图用 --fit crop 和 .gif 输出，不传 --frame。只提取静态图时，指定从 1 开始的帧号，输出 .png。pad 供静态图使用。

```sh
python3 scripts/kit.py prepare examples/card.gif --project ../../.. --slot pilot.portrait --fit crop --focus .5 .35 --zoom 1.5 -o head.gif
python3 scripts/kit.py prepare examples/card.gif --project ../../.. --slot pilot.portrait --frame 6 --fit crop --focus .5 .35 --zoom 1.5 -o head.png
python3 scripts/kit.py prepare harbor.jpg --project ../../.. --slot stage.backdrop --fit crop -o sky.png
```

## 打包并检查

这一份示例设计稿有两个入口，单独选择根进行导出。要制作玩家的作品，请替换草稿路径、ID 和输出名。未指定 --root 时会拒绝无关项目。已存在的输出文件默认受到保护。

```sh
python3 scripts/kit.py build examples/night-shift.source.json --root @shift --asset @beacon.body=examples/lantern.gif --asset @tower.backdrop=examples/port.gif --asset @barge.portrait=examples/crane.gif -o route.json
python3 scripts/kit.py build examples/night-shift.source.json --root @crew --asset @beacon.body=examples/lantern.gif --asset @crew.portrait=examples/card.gif -o pool.json
python3 scripts/kit.py lint route.json pool.json
```

预检会检查引用闭包、字段、数值和图片结构。使用已导入的可信 Godot 4.7.2 游戏工程，还可验证完整图片解码、导入转存、所有关卡和入池机师的战斗场景能否启动。只把自己的可信工程根目录传给 --project。首次使用时先运行 `godot --headless --path ../../.. --editor --import`。

```sh
python3 scripts/kit.py check-schema --project ../../..
python3 scripts/kit.py engine --project ../../.. route.json pool.json
```

如果 schema 不匹配，用游戏当前导出的表核对编号和规则。需要更新本技能时，可从工程运行 `godot --headless --script res://tools/community_kit.gd -- schema`，将输出中 GT_SCHEMA 后的 JSON 与 references/catalog.json 对比，确认变更后更新。离线预检无法判断完整解码、难度或实际帧率。验证结果要写明已完成的层级。

## 在游戏里验证

- 让玩家从首页进「社区创作室」→「导入作品包」→「选择 JSON 文件」。导入只在本机生成新副本。想改原作又保留它，先点「另存一份」。
- 点分类和素材栏可预览图片或复用已有作品。桌面可拖入单张图片。点「调整取景」后拖动金框。保留动图选「裁切全片」，只取单帧则点「暂停动图」后可选「用此帧」。点「应用素材」后点「保存作品」。手绘地形支持撤销、重做、平滑。试战和分享也会保存当前草稿。
- 路线点「开始试战」，检查首发、射击、至少一次波间强化和最终结算。卡池点「卡池试抽」，翻开单抽或十连再选机师试战。试抽不扣官方券。
- 返回给玩家可直接导入的文件和一句玩法提示，明确哪些是默认素材。需要可编辑源稿时附上草稿和已授权素材。不要把多入口草稿当可导入文件。
