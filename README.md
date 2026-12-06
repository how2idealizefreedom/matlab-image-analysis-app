# ImageLab · 交互式图像分析系统

基于 MATLAB App Designer 的模块化图像分析工具，是课程设计原版 `app1.mlapp` 的重构升级版。

## 相比原版的改进

| 维度 | 原版（legacy/app1_course_design.mlapp） | 本版（ImageLab） |
|---|---|---|
| 架构 | 算法逻辑写在回调里，CLAHE/伪彩/Canny 重复实现两遍 | 算法抽离为 `imageAlgorithms`，App 只做调度 |
| FFT 频域分析 | 报告中承诺，代码未实现 | 已实现，可在下拉框选择，实时显示对数幅值频谱 |
| 算法数量 | 3 种（CLAHE/伪彩/Canny） | 7 种（+高斯平滑/Unsharp 锐化/Otsu 阈值/FFT） |
| 伪彩映射 | `ind2rgb(gray, jet(256))` 索引越界隐患 | `gray2ind` 生成合法 1-based 索引，支持 alpha 混合 |
| 可视化 | 仅结果图 | 结果图 + 原图 FFT 参考频谱 + 实时灰度直方图 |
| 交互分割 | 有（drawrectangle + MovingROI） | 保留并增强，支持 ROI 重建 |
| 3D 地貌 | 固定 200×200 | 网格分辨率可选（100–400）+ 色图可选 |
| UI | 深色但字体混乱、硬编码坐标 | uigridlayout 自适应布局，统一深色主题 |
| 测试 | 无 | `tests/testAlgorithms.m` 单元测试 |

## 目录结构

```
matlab-image-analysis-app/
├── src/
│   ├── imageLab.m          # App 主程序（UI + 调度）
│   └── imageAlgorithms.m   # 算法库（纯静态方法，无 UI 依赖）
├── tests/
│   └── testAlgorithms.m    # 单元测试（无图形界面）
├── examples/
│   └── demo.m              # 命令行批处理演示
├── docs/
│   └── 课程设计报告.pdf     # 原课程设计报告
├── legacy/
│   └── app1_course_design.mlapp  # 原始课程设计版本（保留供对照）
└── README.md
```

## 快速开始

需要 MATLAB R2020b+ 及 Image Processing Toolbox。

```matlab
% 方式 1：启动 App
addpath('src');
imageLab

% 方式 2：运行算法自测（命令行）
addpath('src'); addpath('tests');
testAlgorithms

% 方式 3：命令行批处理演示
addpath('src'); addpath('examples');
demo
```

## 算法说明

所有算法在 `imageAlgorithms.m` 中以静态方法实现，输入输出约定：
- 输入：`uint8`（RGB 或灰度）或 `double [0,1]`
- 输出：`uint8`，可直接 `imshow` / `imwrite`

| 方法 | 说明 |
|---|---|
| `clahe(img, clipLimit, numTiles)` | LAB 空间限制对比度自适应直方图均衡 |
| `pseudoColor(img, alpha, cmapName)` | 伪彩色映射，`alpha` 控制与原灰度的混合比例 |
| `cannyEdges(img, threshold)` | Canny 边缘提取，黑底白边 |
| `fftSpectrum(img, logScale)` | 二维 FFT 频谱，`fftshift` + 对数幅值归一化 |
| `gaussianBlur(img, sigma)` | 高斯平滑 |
| `sharpen(img, amount, sigma)` | Unsharp Mask 锐化 |
| `otsuThreshold(img)` | Otsu 自动阈值二值化，返回阈值 |
| `histogramData(img, numBins)` | 归一化灰度直方图数据 |
| `grayscaleSurface(img, gridSize)` | 灰度矩阵降采样，供 3D surf 渲染 |

## 使用流程

1. 点击「导入图像」载入图片（支持 jpg/png/bmp/tif）
2. 在「智能增强与频域」标签选择算法，拖动滑块实时预览
3. 在「交互分割」标签点击「开始交互框选」，拖动红框实时提取 ROI 轮廓
4. 在「3D 地貌」标签选择分辨率和色图，生成可交互旋转的灰度地貌图
5. 点击「导出结果」保存当前处理结果

## 背景

原项目为南开大学「信号与系统 / 数字信号处理」课程设计，主题为西湖水图像分析。本重构版保留了核心功能，补齐了设计中承诺但未实现的 FFT 频谱分析，并做了工程化改进。

## License

MIT
