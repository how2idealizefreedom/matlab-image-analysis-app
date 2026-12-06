function demo()
%DEMO 命令行批处理演示（无需启动 GUI）
%   在 MATLAB 中运行：
%     >> addpath('src'); addpath('examples'); demo
%
%   演示所有算法，并把结果拼成一张对比图保存为 demo_result.png。

    img = imread('peppers.png');

    results = {
        imageAlgorithms.clahe(img, 0.02, [8 8]),        'CLAHE';
        imageAlgorithms.pseudoColor(img, 0.8, 'jet'),   '伪彩色';
        imageAlgorithms.cannyEdges(img, [0.05 0.2]),    'Canny 边缘';
        imageAlgorithms.fftSpectrum(img, true),         'FFT 频谱';
        imageAlgorithms.gaussianBlur(img, 2),           '高斯平滑';
        imageAlgorithms.sharpen(img, 1.5, 1),           'Unsharp 锐化';
        imageAlgorithms.otsuThreshold(img),             'Otsu 阈值'
    };

    figure('Name', 'ImageLab 算法演示', 'Color', 'w');
    for i = 1:size(results, 1)
        subplot(2, 4, i);
        imshow(results{i, 1});
        title(results{i, 2});
    end
    subplot(2, 4, 8);
    [counts, centers] = imageAlgorithms.histogramData(img, 256);
    bar(centers, counts, 'BarWidth', 1, 'EdgeColor', 'none');
    title('原图灰度直方图');

    saveas(gcf, 'demo_result.png');
    fprintf('演示完成，结果已保存为 demo_result.png\n');
end
