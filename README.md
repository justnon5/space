# Starfleet Drift · 卡尔德拉协定

[留言或贴截图](https://github.com/justnon5/space/issues/2) · [新建 Issue](https://github.com/justnon5/space/issues/new) · [查看已有反馈](https://github.com/justnon5/space/issues)

试玩时卡在哪一步，或想把哪处画面、操作改成什么样，都可以告诉我们。已有相同问题，直接在原帖补充就好。我们会定期查看新帖和评论，修改并验证后，把相关提交关联到原帖。

《卡尔德拉协定》是一段用 Godot 制作的原创三维星际短篇。**潮栖文明**的撤离船队押注于一条虫洞航道。**镜序文明**怀疑航道会把未知污染带进自己的星域，坚持封锁。玩家驾驶潮栖护航舰穿越虫洞，在对峙中目睹共同导航星标被光粒击中，以及撤离港被二向箔的降维前沿压向平面。

星标失效后，双方都失去了共同坐标。玩家借卡尔德拉黑洞的透镜环重新标定航线，再把安全走廊与隔离扫描广播给两支舰队，换取一次共同停火。在最后一幕，玩家护送船队穿越虫洞返航。

光粒和二向箔的意象来自刘慈欣《三体Ⅲ：死神永生》。两方文明、撤离港、虫洞航线和停火情节均为项目原创。黑洞外观参考 NASA 对阴影、吸积盘和引力透镜的说明。[《死神永生》出版信息](https://www.hayakawa-online.co.jp/shop/g/g0005210020/) · [NASA Black Hole Anatomy](https://science.nasa.gov/universe/black-holes/anatomy/)

## V5.2 护航版

这是在 [V5.1](https://github.com/justnon5/space/tree/aa813ccc2624d4c953fd2204ec1ba408b3b0d3e1) 上开发的本地增强版。版本号标识这次工程改动，F8 仍在原有的五组视觉设置间切换。

| 标题页 | 从哪里开始 |
| --- | --- |
| Enter | 手动驾驶，画面下方给出下一步可执行的操作 |
| G | 从自动对准虫洞开始，随时用操纵键接管 |
| D | 自动播放完整剧情，包含两条路线的三维对照。按 Enter 中途接手 |
| V | 从黑洞观测和航线实验开始，广播安全航线后可继续护送返航 |
| F1 | 飞行手册 |

### 课堂演示建议

1. 标题页按 V。先看光源 A 的单峰，再切到 B。每秒采样 64 次，先显示时域波形，收满 128 点后显示频谱。相隔 32 点的两个窗口均检测到 6 Hz 和 11 Hz，才会在第 2.5 秒锁定目标。光源 C 不能通过。
2. 拖动三维图或用 A、D、W、S 旋转。用方括号键切换切面。航线固定在第 16 层，即从零开始计数的第 15 层。即使看到边缘的低浓度切面，直航仍被拦截。点右侧的“归位”回到飞行层。
3. 直航峰值约 0.935，超过 0.38。按上或下方向键改为绕行，峰值降到约 0.113。图中圆点标记实际峰值采样位置。按 F 广播，观察闪两下灯的育苗船加入编队。
4. 按 G 导航，留意虫洞框架的指示灯。进入范围后按 E 返航。末句对白结束后，归航日志会列出识别频率和最终航线读数。

## 运行

拿到 Windows 成品时，解压整个目录，保持 StarfleetDrift.exe 和 StarfleetDrift.pck 相邻，双击前者即可。下列步骤用于从源码运行或重新导出。

### Windows x64

在项目根目录打开 PowerShell。Setup 下载 [Godot 4.6.3 稳定版](https://github.com/godotengine/godot-builds/releases/tag/4.6.3-stable) 并导入资源。便携引擎、下载缓存和用户数据保存在 Git 忽略的 `.tools/` 中。脚本在解压前校验官方发布的 SHA-256。

```powershell
.\tools\windows\godot.ps1 Setup
.\tools\windows\godot.ps1 Play
```

把 Play 换成 Editor、Demo 或 Lab 可打开编辑器、自动演示或航线实验。Verify 会导入资源并运行两套测试。已有引擎时可指定控制台路径，如下所示。

```powershell
.\tools\windows\godot.ps1 Verify -Godot 'C:\Godot\Godot_v4.6.3-stable_win64_console.exe'
```

仅打包时需要导出模板。使用上述便携安装时，先运行一次 Templates。官方模板压缩包约 1.26 GB，脚本只解压 Windows x64 所需的文件。Export 预生成 17 个游戏音效，再导入、导出并附上操作说明和引擎许可。默认输出到 dist/Windows，可用 -OutputDir 更改目录。

```powershell
.\tools\windows\godot.ps1 Templates
.\tools\windows\godot.ps1 Export
```

### 使用已安装的 Godot

用 Godot 4.6 打开 [project.godot](project.godot)。导出时在编辑器安装与当前引擎版本一致的模板，使用 Windows Desktop 或原有 macOS 预设。也可以给 Export 传入 -Godot。命令行在双横线之后接受以下参数。

| 参数 | 作用 |
| --- | --- |
| --play | 跳过标题直接驾驶 |
| --demo | 播放完整示范 |
| --lab | 进入三维航线实验 |
| --demo --clean | 无 HUD、无字幕、无结算菜单，保留原先的纯镜头节奏 |
| --trace-flight | 在运行日志写入阶段、航线峰值和归航状态，便于验证打包版本 |

## 项目结构

| 路径 | 用途 |
| --- | --- |
| `project.godot`、[launch.tscn](launch.tscn)、[main.tscn](main.tscn) | 启动场景继承飞行场景，后者可直接用于基准与测试 |
| [flight_console.gd](scripts/flight_console.gd)、[title_orbit.gd](scripts/title_orbit.gd) | 动态标题、暂停、飞行手册、接管和归航记录 |
| [route_volume.gd](scripts/route_volume.gd)、[route_volume.gdshader](shaders/route_volume.gdshader) | 三维航线投影、切面和浓度体绘制 |
| [nursery_ship.gd](scripts/nursery_ship.gd)、[gate_rig.gd](scripts/gate_rig.gd) | 旋转栖息舱、双闪信号与实体导航环 |
| `scripts/main.gd` | 飞行、剧情和场景协调 |
| `scripts/flight_hud.gd`、`scripts/spectrum_view.gd` | 飞行 HUD 布局与频谱绘制 |
| `scripts/story.gd`、`scripts/story_captions.gd` | 中文护航日志、舰队通讯、剧情触发和字幕排版 |
| `scripts/` 中的其他脚本 | 舰船、视效、频谱分析与航线判定 |
| `shaders/`、`assets/` | 着色器、材质和场景资源 |
| `assets/music/`、`tools/gameplay_score.gd`、`tools/score_v4.mjs` | 七首配乐及离线生成脚本 |
| `tests/` | 自动验证与渲染基准 |
| `tools/windows/` | Windows 的引擎配置、启动和验证 |
| `tools/cinematic.gd`、`tools/cinematic_audio.py` | 电影版镜头和配乐导出 |
| `cankao/` | 星际题材的音画参考及在游戏中的应用 |

## 体验路线

1. 标题页按 Enter 开始，按 **G** 对准虫洞，提示出现后按 **E** 穿越。
2. 抵达暖色星域后继续直飞，或按 **G** 自动接近争议星标。
3. 依次观看光粒打击、二向箔降维和黑洞观测。在黑洞观测中用 **← / →** 切换光源，等频谱确认育苗船。用 **↑ / ↓** 比较航线，按 **[ / ]** 浏览浓度切面。找到低于阈值的路线后，按 **F** 广播。
4. 停火后按 **G** 调转机头对准虫洞，再按 **E** 护送船队回到出发星域。

| 按键 | 功能 |
| --- | --- |
| W / S、A / D、↑ / ↓、Q / Z | 推力、偏航、俯仰、滚转 |
| Shift、鼠标右键拖动、滚轮、C | 加速、环绕、缩放、战术视角 |
| G | 开关自动导航。偏离航线时先回到入口前方，再对准虫洞减速停稳。对峙阶段改为接近星标 |
| 1 / 2 / 3 | 主线演出之外分别预览光粒、二向箔、黑洞 |
| Backspace | 离开独立预览，或跳过主线中的光粒和二向箔镜头 |
| F2 / F3 | 切换小行星渲染模式和星云的 12、22、36 步采样 |
| F4 | 虫洞表面在平面、IFFT 位移、位移加法线三档间切换 |
| F5 | 切换电影光影与标准光影，开局默认为电影光影 |
| F6 | 开启或关闭游戏配乐，音效独立播放 |
| F7 | 在自动选曲和七首曲目之间循环，自动模式显示 MUSIC AUTO |
| F8 | 循环切换 V5 → V1 → V2 → V3 → V4 → V5，舰外看 HUD，V3 起可看座舱中控屏 |
| Space | 开火演示，V3 起穿越后优先瞄准前方敌舰 |
| N | 独立开关中文剧情字幕，按 R 重开保留选择 |
| V | 观测时在透镜和三维航线图之间切换 |
| Tab / F1 / F11 | 渲染诊断、飞行手册、窗口或全屏 |
| H / R | 显隐 HUD、重新开始当前模式 |
| Esc 或 P | 暂停或继续，暂停页可重开、返回标题和退出 |

## 中文剧情字幕

Windows 下运行 `.\tools\windows\godot.ps1 Demo` 可看完整演示。字幕从护航日志开始，跟着岑禾寻找育苗船。舰外字幕位于画面下方，入舱后移至舷窗顶框。穿越和光粒命中时留出画面。剧情以文字呈现，保留原有配乐和音效。

- **演示模式**在航线对照之外默认隐藏飞行界面，按 **H** 可恢复。V5 自动演示有 12 段文字。要录制无界面、无字幕的画面，可运行 `godot --path . -- --demo --clean`。
- **手动飞行**开场先提示育苗船的信号，方便直接按 **G** 接近虫洞。在黑洞前，只有扫描确认目标后才会出现岑禾的回应。选好安全路线并按 **F** 广播后，才会收到停火指令。独立预览场景时暂停显示主线字幕。
- **版本对照**继续用 **F8** 切换 V1 至 V5。字幕是各版本共用的独立选项，按 **N** 可随时切换。中文优先使用系统的微软雅黑，也支持思源黑体系列和苹方等字体。

## 视觉版本

| 版本 | 出发与虫洞 | 二向箔撤离港 |
| --- | --- | --- |
| **V1 经典舰外** | 原 58° 追尾与虫洞左后上方机位，三艘飞船 | 原环形港和原运镜 |
| **V2 广角观测** | 四艘飞船，接近虫洞时切入观察舰的斜侧舷窗，视场扩至约 77° | 桁架式撤离港，镜头从泊位近处侧后拉到降维波前全景 |
| **V3 驾驶舱与舰战** | 环绕式前窗、实时中控屏和侧台，穿越后启用错时交火和空间音效 | 保留 V2 港口与拉远镜头 |
| **V4 舰队与返航** | 近景拉远展示新舰体，沿用 V3.1 入舱机位，交火和返航时移向侧后方 | 保留撤离港，增加行星大气和星环投影 |
| **V5 长镜头** | 默认版。放慢出航和交火，编队随虫洞加速，尾焰随航速伸缩 | 延长降维过程，从撤离港转向黑洞后连续推近 |

按 **F8** 切换版本，清除正在播放的弹道和交火音效，剧情进度不变。按 **R** 重开保留本次选择，重新启动游戏默认 V5。

### V5 演示节奏

在项目目录运行 `.\tools\windows\godot.ps1 Demo`。以下时长来自 30 FPS 自动演示，出航包含驾驶舱镜头，交火包含出洞后的观察时间。

| 片段 | V4 | V5 |
| --- | ---: | ---: |
| 出航至首次进入虫洞 | 6.2 秒 | 12.6 秒 |
| 首次穿越 | 3.45 秒 | 4.85 秒 |
| 出洞至光粒来袭 | 约 6.7 秒 | 约 11 秒 |
| 光粒打击 | 5.4 秒 | 7.2 秒 |
| 撤离港降维 | 8.2 秒 | 10 秒 |
| 黑洞观测至自动广播 | 4.4 秒 | 12.25 秒，纯镜头 6.4 秒 |

正常游玩可随时调节油门，满足入口条件后按 **E** 就能穿越。V5 首次出洞的初始油门约为 24%，自动演示为 12.5%。返航穿越仍为 3.45 秒。穿越、光粒和降维开始后会保持本段的音画速度。要完整对比节奏，请先按 **F8** 选版本，再按 **R** 重开。

V5 的[推进器](shaders/drive_plume.gdshader)沿视线采样喷口后的发光气流。切入光粒、港口和停火时，[叠化层](scripts/scene_dissolve.gd)在纯镜头时短暂保留上一镜的末帧，有仪表时用短暂暗场过渡。降维尾声从港口沿视线转向黑洞，再沿弧线推近。配乐在出洞前提前进入下一主题，交火间隙恢复音量。

### 共有操作

- **V4 运镜**　开场从主舰左后方拉远，出洞时向右侧移，返航时回到左舷。右键拖动、滚轮、切换战术视角或手动转向会取消当前星域的自动运镜。自动演示延长了入舱和交火的观看时间。正常游玩仍由玩家选择穿越时机。

- **观察舰**　开局按 **G** 自动接近虫洞，镜头从 69° 舰外跟随移入第四艘船，透过舷窗斜看另外三艘。仪表显示主舰速度、虫洞距离与推力。按住右键可小幅转头，按 **C** 切换战术视角。
- **V3 至 V5 交火**　按 **E** 穿越后，护航舰与对方舰队交替开火。按 **Space** 向前方敌舰开火，目标超出射界时曳光弹继续飞行。交火仅用于演出，不计算伤害，不改变停火条件。
- **撤离港**　自由飞行时按 **2** 预览二向箔。镜头先掠过接驳艇、货箱和压力舱，再从距降维中心约 51 米拉远至 151 米。演出中按 **F8** 可在同一进度对照两版。

[广角运镜与太空港参考](cankao/广角运镜与太空港参考.md)

**V3.1 修复**　V3 出洞时移除了旧版命中光圈。入舱和退回舰外使用不同的切换距离，按 E 后保留当前视角，等隧道遮住画面再重置镜头。舱内右键转头和舰外环绕分别记录。各版本共用[自动导航](scripts/flight_guidance.gd)，支持从虫洞背面和偏离航线的远处返回。

[V4 舰体、运镜与配乐参考](cankao/V4舰队与返航.md) · [舰体生成](scripts/fleet_hull.gd) · [金属蒙皮与引擎](shaders/fleet_skin.gdshader)

## 复现与验证

首次克隆后，先用编辑器打开项目并等待资源导入，也可以运行 `godot --headless --path . --import`。随后在项目目录执行以下命令。可将 `godot` 换成本机可执行文件的完整路径。

```sh
godot --headless --path . --fixed-fps 60 --script res://tests/verify.gd
godot --headless --path . --fixed-fps 60 --script res://tests/verify_bridge.gd
godot --path . --script res://tests/benchmark.gd
```

第一条验证 FFT 频点与二维 IFFT 余弦解、单峰拒绝、越界路线拦截、虫洞穿越、停火和返航。第二条经由实际启动场景检验菜单、暂停、接管、实验、重开和结算。第三条固定相机，比较三种小行星绘制模式和三种星云采样质量。出发机位的 1,030 颗小行星，全高模合计 1,318,400 个三角形，距离 LOD 合计 57,680 个。岩体由三组噪声变形的二十面体生成，法线沿变形表面估算，每组使用 1,280、80、20 面三个距离档。

## 算法实现

- [fourier.gd](scripts/fourier.gd) 实现原地基 2 蝶形运算。一维 FFT 从 128 个固定时钟采样点恢复频谱，连续两个窗口同时出现 6 Hz 和 11 Hz 峰值才确认育苗船。
- [gate_waves.gd](scripts/gate_waves.gd) 在 64 × 64 周期频域放置六对共轭系数。CPU 按行、列做逆变换并更新浮点贴图，[虫洞着色器](shaders/wormhole.gdshader) 用贴图改变网格顶点和光照。
- [quarantine.gd](scripts/quarantine.gd) 以三线性插值重建 32³ 浓度网格。可视化切面可滚动，路线判定固定在实际飞行层。同一插值器同时驱动切面颜色和航线准入。每段路径取含端点的 65 个样点计算峰值。三维视图把相同的网格上传为浮点体纹理，使用体素中心坐标进行硬件插值。直航和绕行均按同一阈值判定。
- [sky_volume.gd](scripts/sky_volume.gd) 用固定种子初始化 64³ 的周期噪声纹理。星云着色器沿视线采样该纹理。虫洞波面在飞行时由单个后台任务计算，主线程负责提交纹理，离线录制时按帧同步求解。
- [ocean_world.gdshader](shaders/ocean_world.gdshader) 与 [atmosphere.gdshader](shaders/atmosphere.gdshader) 共同绘制返航行星，海岸、云层、高光、夜侧灯光和大气边缘随观察方向变化。

[材质来源](assets/materials/SOURCES.md) · [星空资源与视觉参考](assets/sky/SOURCES.md)

## 游戏音效与演出

V3 的[驾驶舱](scripts/flight_deck.gd)和舷窗反光共用一张[仪表画面](scripts/bridge_display.gd)。[交火](scripts/fleet_battle.gd)按发射位置计算飞行时间，命中点跟随目标的局部坐标。冲击沿椭球形护盾扩散，碎片继承目标速度。[五种战斗音效](scripts/battle_audio.gd)在启动时合成并缓存，分别在炮口、近距离掠过点和命中处播放。F6 只开关配乐。

虫洞低鸣随接近距离增强，穿越和抵达分别有独立音效。卡尔德拉黑洞的监听声从二向箔尾段进入，持续到观测结束。舰队以短间隔点射，炮口和盾面命中分别播放位置音效。光粒打击使用局部闪光、沿表面传播的热前沿和定向抛射。二向箔用同一个径向波前控制薄片边缘、船坞几何压缩和投影纹理。

[原创音效合成](scripts/sound_synthesis.gd) · [星际音画设计参考](cankao/星际音画参考.md)

## 游戏配乐

V4 和 V5 自动模式下，出航播放 **Soundings**，舰队对峙播放 **Redshift**，虫洞和异常观测播放 **Parallax**，停火与返航播放 **Moorings**。在项目根目录运行 `node tools/score_v4.mjs` 可用 Node.js 和 FFmpeg 重新生成四首 Ogg。游戏直接读取成品，无需安装这些工具。

V1 至 V3 自动模式下，巡航与返航播放 **Voyage**，舰队对峙播放 **Contact**，虫洞穿越和异常观测播放 **Anomaly**。曲目之间交叉淡化，穿越、交火和灾变事件会压低配乐。F6 和 F7 的设置保存在本机。手动指定曲目时，切换版本和场景均保留该曲目。

原三首曲子由 [gameplay_score.gd](tools/gameplay_score.gd) 生成。运行 `godot --headless --path . --script res://tools/gameplay_score.gd -- <已有输出目录>` 可生成 WAV。发布时将 WAV 编码为 Ogg Vorbis，例如 `ffmpeg -i voyage.wav -c:a libvorbis -q:a 5 voyage.ogg`。

[舰船材质与场景配乐参考](cankao/舰船材质与场景配乐参考.md)

## 游戏中的电影光影

正常飞行默认启用主体轮廓光、分场景曝光、辉光和色彩分级。虫洞穿越动画在调色层下方，HUD、频谱和操作提示在其上方。F5 可即时比较标准光影，F3 可调整星云采样开销。

## 电影版

七段镜头使用独立摄影机和 2560 × 1080 渲染目标。可在 Godot 中预览画面，也可导出原生 RGB24 帧和单独的配乐音轨。

```sh
godot --path . --script res://tools/cinematic.gd
godot --path . --disable-render-loop --fixed-fps 30 --script res://tools/cinematic.gd -- --raw-file=/tmp/cinematic.rgb
python3 tools/cinematic_audio.py /tmp/score.wav
ffmpeg -f rawvideo -pixel_format rgb24 -video_size 2560x1080 -framerate 30 -i /tmp/cinematic.rgb -i /tmp/score.wav -c:v libx264 -crf 17 -pix_fmt yuv420p -c:a aac -movflags +faststart -shortest cinematic.mp4
```

配乐脚本依赖 NumPy。未压缩的 RGB24 文件约 8.2 GB。
