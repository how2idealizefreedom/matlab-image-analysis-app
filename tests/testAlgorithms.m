function testAlgorithms()
%TESTALGORITHMS 算法库单元测试（无需图形界面）
%   在 MATLAB 命令行运行：
%     >> addpath('src'); addpath('tests'); testAlgorithms
%
%   全部断言通过会打印 "ALL TESTS PASSED"。

    img = imread('peppers.png');   % MATLAB 自带示例图
    gray = rgb2gray(img);
    passed = 0;
    total  = 0;

    function check(condition, name)
        total = total + 1;
        assert(condition, ['FAILED: ' name]);
        fprintf('  [PASS] %s\n', name);
        passed = passed + 1;
    end

    fprintf('Running imageAlgorithms tests...\n');

    % --- 类型转换 ---
    out = imageAlgorithms.toGray(img);
    check(isequal(size(out), size(gray)) && isa(out, 'uint8'), 'toGray: rgb -> gray uint8');
    out = imageAlgorithms.toUint8(mat2gray(double(gray)));
    check(isa(out, 'uint8'), 'toUint8: double -> uint8');

    % --- CLAHE ---
    out = imageAlgorithms.clahe(img, 0.02, [8 8]);
    check(isequal(size(out), size(img)) && isa(out, 'uint8'), 'clahe: color preserves size/type');
    out = imageAlgorithms.clahe(gray, 0.02, [8 8]);
    check(isequal(size(out), size(gray)), 'clahe: gray input');

    % --- 伪彩（原实现的索引越界隐患已修复）---
    out = imageAlgorithms.pseudoColor(img, 1, 'jet');
    check(size(out,3) == 3 && isa(out, 'uint8'), 'pseudoColor: alpha=1 returns rgb');
    outBlend = imageAlgorithms.pseudoColor(img, 0.5, 'parula');
    check(~isequal(out, outBlend), 'pseudoColor: alpha changes output');
    check(size(imageAlgorithms.pseudoColor(img, 0, 'jet'),3) == 3, ...
          'pseudoColor: alpha=0 still valid rgb');

    % --- Canny ---
    out = imageAlgorithms.cannyEdges(img, [0.05 0.2]);
    check(isa(out,'uint8') && all(out(:)==0 | out(:)==255), 'canny: binary uint8 output');
    out2 = imageAlgorithms.cannyEdges(img, [0.5 0.9]);
    check(~isequal(out, out2), 'canny: threshold changes edges');

    % --- FFT 频谱（原设计承诺但未实现的功能）---
    [spec, mag] = imageAlgorithms.fftSpectrum(img, true);
    check(isequal(size(spec), size(gray)) && isa(spec,'uint8'), 'fftSpectrum: uint8 spectrum');
    check(all(mag(:) >= 0), 'fftSpectrum: log magnitude non-negative');

    % --- 高斯 / 锐化 ---
    out = imageAlgorithms.gaussianBlur(img, 2);
    check(isequal(size(out), size(img)), 'gaussianBlur: size preserved');
    out = imageAlgorithms.sharpen(img, 1.5, 1);
    check(isequal(size(out), size(img)) && isa(out,'uint8'), 'sharpen: size/type preserved');

    % --- Otsu ---
    [bw, t] = imageAlgorithms.otsuThreshold(img);
    check(t >= 0 && t <= 1, 'otsuThreshold: threshold in [0,1]');
    check(all(bw(:)==0 | bw(:)==255), 'otsuThreshold: binary output');

    % --- 直方图 ---
    [counts, centers] = imageAlgorithms.histogramData(img, 256);
    check(abs(sum(counts)-1) < 1e-6, 'histogramData: counts normalized');
    check(numel(centers) == 256, 'histogramData: 256 bins');

    % --- 3D 曲面数据 ---
    s = imageAlgorithms.grayscaleSurface(img, 200);
    check(isequal(size(s), [200 200]), 'grayscaleSurface: downsampled to 200x200');

    fprintf('\nALL TESTS PASSED (%d/%d)\n', passed, total);
end
