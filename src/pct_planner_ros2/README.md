# PCT Planner ROS2 使用说明

这个 workspace 是把原始 PCT planner 接到 ROS2 Humble 的调试工程，路径为：

```bash
/home/orin/workspace/pct_planner_ros2_ws
```

它和 `fast_lio_ws` 分开，不会污染原来的建图定位工程。当前使用的输入点云是：

```bash
/mnt/nvme/workspace/fast_lio_ws/maps/fastlio/m20_3d_map.pcd
```

Open3D 和 CuPy 使用这个虚拟环境：

```bash
/home/orin/venv/m20_nav_cupy
```

## 目录说明

```text
PCT_planner/                  原始 PCT planner 代码拷贝，含 tomography 和 planner 核心
src/pct_planner_ros2/         ROS2 适配包
src/pct_planner_ros2/config/  当前使用的 YAML 和 RViz 配置
src/pct_planner_ros2/launch/  生成 tomogram、启动 planner、打开 RViz 的 launch 文件
build/ install/ log/          colcon 生成目录，不需要提交 GitHub
```

ROS2 Python 节点在：

```text
src/pct_planner_ros2/pct_planner_ros2/
```

主要文件作用：

```text
pct_tomography_node.py   PCD 转 PCT tomogram
pct_planner_node.py      读取 tomogram 并规划 /pct_path
pct_map_viz_node.py      在 RViz 发布原始 PCD 和 tomogram 可视化
pct_paths.py             PCT 路径、PYTHONPATH、LD_LIBRARY_PATH 辅助函数
check_env.py             环境检查命令 pct_check_env
```

## 环境加载

每次打开新终端，先执行：

```bash
cd /home/orin/workspace/pct_planner_ros2_ws
source ./pct_env.sh
```

`pct_env.sh` 会加载：

```text
ROS2 Humble
install/setup.bash
PCT planner Python 路径
PCT C++/pybind 动态库路径
/home/orin/venv/m20_nav_cupy
```

## 编译

修改 launch、YAML、Python 节点或 README 后，执行：

```bash
cd /home/orin/workspace/pct_planner_ros2_ws
source ./pct_env.sh
colcon build --packages-select pct_planner_ros2
source ./pct_env.sh
```

如果改了 PCT C++/pybind 核心，再执行：

```bash
./src/pct_planner_ros2/scripts/build_pct_core.sh
```

检查环境：

```bash
ros2 run pct_planner_ros2 pct_check_env
```

## 当前稳定的 Tomogram 参数

参数文件：

```bash
src/pct_planner_ros2/config/tomography.yaml
```

当前保存的稳定版本：

```yaml
output_tomogram_name: "m20_3d_map"
resolution: 0.15
ground_h: -1.0
slice_dh: 0.5
kernel_size: 5
interval_min: 0.45
interval_free: 0.3
slope_max: 0.6
step_max: 0.4
standable_ratio: 0.1
cost_barrier: 50.0
safe_margin: 0.15
inflation: 0.05
```

生成 tomogram：

```bash
ros2 launch pct_planner_ros2 m20_tomography_rviz.launch.py
```

输出文件：

```bash
PCT_planner/rsc/tomogram/m20_3d_map.pickle
```

注意：`ros2 launch` 实际读取的是 `install/pct_planner_ros2/share/...` 下的 YAML。修改 `src/pct_planner_ros2/config/tomography.yaml` 后，必须重新 `colcon build`，否则 launch 仍然会用旧参数。

## 当前稳定的规划参数

当前推荐直接启动：

```bash
ros2 launch pct_planner_ros2 m20_pct_rviz.launch.py
```

等价于：

```bash
ros2 launch pct_planner_ros2 m20_pct_rviz.launch.py \
  tomogram_file:=m20_3d_map \
  tomogram_visual_cost_max:=45 \
  step_cost_weight:=1.0
```

当前默认规划参数：

```text
tomogram_file = m20_3d_map
a_star_cost_threshold = 45.0
step_cost_weight = 1.0
layer_match_height_tolerance = 1.2
tomogram_visual_cost_max = 45.0
```

RViz 中使用 `Interact` 工具拖动：

```text
start_pos
end_pos
```

规划结果发布到：

```bash
/pct_path
```

显示完整 tomogram，包括红色高代价区域：

```bash
ros2 launch pct_planner_ros2 m20_pct_rviz.launch.py \
  tomogram_visual_cost_max:=50
```

`tomogram_visual_cost_max` 只影响 RViz 显示，不会修改真实规划地图。

## 是否会定期重新规划

会定期检查，但不会无条件一直重新规划。

当前参数在：

```bash
src/pct_planner_ros2/config/pct_planner.yaml
```

关键项：

```yaml
auto_plan: true
replan_interval: 1.0
position_epsilon: 0.01
```

含义：

```text
每 1 秒检查一次。
只有起点/终点变化超过 0.01m，或动态感知层变化时，才重新规划。
```

如果 `start_source:=fixed`，拖动 `start_pos/end_pos` 后会重新规划。

如果 `start_source:=odom`，机器人 odom 更新起点，机器人移动后会触发重新规划：

```bash
ros2 launch pct_planner_ros2 m20_pct_rviz.launch.py \
  start_source:=odom \
  odom_topic:=/odom_body
```

## Launch 文件说明

### m20_tomography_rviz.launch.py

用途：当前 m20 地图生成 tomogram，并打开 RViz。

```bash
ros2 launch pct_planner_ros2 m20_tomography_rviz.launch.py
```

建图参数来自：

```bash
src/pct_planner_ros2/config/tomography.yaml
```

### m20_pct_rviz.launch.py

用途：当前 m20 交互式规划调试。它会启动：

```text
pct_planner_node
pct_map_viz_node
rviz2
```

会发布：

```text
/global_points   原始 PCD 可视化
/tomogram        PCT tomogram 可视化
/pct_path        规划路径
```

### tomography.launch.py

用途：通用 tomogram 生成，不打开 RViz。

它现在和 m20 版本一样，只从 `tomography.yaml` 读取建图参数，不在 launch 里覆盖参数。

```bash
ros2 launch pct_planner_ros2 tomography.launch.py
```

### pct_planner.launch.py

用途：通用 planner-only，不打开 RViz，不发布 PCD/tomogram 可视化。

默认参数已经和当前 m20 稳定规划参数对齐：

```text
tomogram_file = m20_3d_map
a_star_cost_threshold = 45.0
step_cost_weight = 1.0
layer_match_height_tolerance = 1.2
```

后续接入机器人系统，只需要规划节点和 `/pct_path` 时可以用：

```bash
ros2 launch pct_planner_ros2 pct_planner.launch.py
```

## 常见问题

### RViz 里看起来紫色很多，是否代表全部可通行？

不一定。颜色来自 `PointCloud2` 的 intensity 映射，真实是否可通行要看 cost。

规划失败时终端会打印：

```text
plan_info={... 'cost': ...}
```

判断：

```text
cost = 50        tomogram 中已经是障碍
cost < 45        当前默认 planner 可以搜索
45 < cost < 50   高代价区域，默认会尽量避开或拒绝
```

### 路径太贴墙怎么办？

先调 planner，不要马上重新生成 tomogram：

```bash
step_cost_weight:=1.0
```

如果仍然贴墙，再考虑重新生成 tomogram，并适当增大：

```yaml
safe_margin
inflation
```

### 门洞或楼梯看起来可走但规划不过怎么办？

先用完整显示排查：

```bash
ros2 launch pct_planner_ros2 m20_pct_rviz.launch.py \
  tomogram_visual_cost_max:=50
```

然后看终端 `plan_info`。

如果目标点 cost 是 50，说明该点被 tomogram 判成障碍，需要重新调 `tomography.yaml`。

如果同一 XY 有可走层但 marker 高度差太大，`layer_match_height_tolerance` 会影响层匹配。当前默认是：

```text
layer_match_height_tolerance = 1.2
```

## 上传 GitHub 注意事项

不要提交这些生成文件：

```text
build/
install/
log/
PCT_planner/rsc/tomogram/*.pickle
PCT_planner/rsc/pcd/*.pcd
*.pyc
__pycache__/
```

这些已写入根目录 `.gitignore`。

如果需要共享 `m20_3d_map.pickle`，建议放 GitHub Release、网盘或 Git LFS，不建议直接提交到普通 Git 历史。


## 动态全局路径感知

这个仓库现在已经同步了当前导航工程里的动态避障版本。它仍然使用静态 tomogram 做基础可通行性判断，但可以额外从 `/scan` 或点云把机器人附近的动态障碍写进 PCT core 的临时代价层。

机制：

```text
static_cost      来自离线生成的 tomogram
perception_cost  来自在线 LaserScan/PointCloud2
实际查询 cost    max(static_cost, perception_cost)
```

这层临时代价同时进入 A* 搜索和 DenseElevationMap 优化查询；不会修改离线 tomogram，也不会重新生成 `m20_3d_map.pickle`。

单独 RViz 调试默认关闭动态感知，启用方式：

```bash
ros2 launch pct_planner_ros2 m20_pct_rviz.launch.py \
  global_path_perception_enabled:=true \
  global_path_perception_scan_topic:=/scan
```

常用参数：

```text
global_path_perception_width = 4.0
global_path_perception_height = 4.0
global_path_perception_inflation_radius = 0.60
global_path_perception_cost_scaling_factor = 5.0
global_path_perception_persistence = 1.0
global_path_perception_min_range = 0.45
global_path_perception_height_tolerance = 0.75
```

调参方向：

```text
width/height        感知窗口大小，调大能更早绕障，但会增加计算量
inflation_radius    动态障碍膨胀半径，越大绕得越远
cost_scaling_factor 膨胀代价衰减速度，越大越贴近障碍才高代价
persistence         动态障碍保留时间，越大越稳定但残留更久
height_tolerance    点云高度匹配 tomogram 层的容差，上下楼时过小可能匹配不到
```

改了 C++/pybind core 后必须重新编译：

```bash
./src/pct_planner_ros2/scripts/build_pct_core.sh
colcon build --packages-select pct_planner_ros2
source ./pct_env.sh
```

