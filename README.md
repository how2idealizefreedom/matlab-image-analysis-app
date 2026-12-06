# ImageLab

一个 MATLAB 图像处理小工具。最早是信号与系统课设做的西湖水图像分析，后来把代码重写了一遍——算法和界面拆开了，也补上了报告里写了但当时没做出来的 FFT 频谱。

能做的事：

- 增强：CLAHE、伪彩色、Canny 边缘、高斯模糊、Unsharp 锐化、Otsu 二值化
- FFT 频谱（对数幅值）和实时灰度直方图
- 鼠标拖框选 ROI，右边同步出轮廓
- 灰度转 3D 地貌图，能转着看，分辨率和色图可调
- 结果存成 png / jpg / bmp

跑起来需要 MATLAB 和 Image Processing Toolbox。

```matlab
addpath('src')
imageLab        % 打开界面
```

不想开界面，命令行也能用：

```matlab
addpath('src'); addpath('tests')
testAlgorithms  % 跑一遍算法自测

addpath('src'); addpath('examples')
demo            % 批量跑所有算法，输出 demo_result.png
```

代码怎么放的：

- `src/imageLab.m` — 界面
- `src/imageAlgorithms.m` — 算法，纯函数，不依赖界面
- `tests/` — 测试
- `examples/` — 命令行 demo
- `legacy/` — 课设原版 `app1.mlapp`，留着对比
- `docs/` — 课设报告

算法都在 `imageAlgorithms.m` 里，输入 `uint8` 或 0–1 的 `double`，输出 `uint8`，直接 `imshow` / `imwrite` 就行。

License: MIT
