# ImageLab

MATLAB 图像处理 App，含 CLAHE 增强、伪彩色、Canny 边缘、FFT 频谱、高斯模糊、锐化、Otsu 阈值、ROI 轮廓提取和灰度 3D 地貌图。

## 运行

需要 MATLAB 和 Image Processing Toolbox。

```matlab
addpath('src')
imageLab
```

算法自测和命令行演示：

```matlab
addpath('src'); addpath('tests')
testAlgorithms

addpath('src'); addpath('examples')
demo
```

## 代码结构

- `src/imageLab.m` — App 界面
- `src/imageAlgorithms.m` — 算法函数，输入 `uint8` 或 0–1 的 `double`，输出 `uint8`
- `tests/testAlgorithms.m` — 测试
- `examples/demo.m` — 批量演示
- `legacy/app1_course_design.mlapp` — 课程设计原版
- `docs/课程设计报告.pdf` — 课程设计报告

## License

MIT
