classdef imageAlgorithms
%IMAGEALGORITHMS 图像分析算法库（纯函数，无 UI 依赖）
%
%   所有算法均为静态方法，输入输出统一约定：
%     - 输入图像：uint8（rgb 或 gray）或 double [0,1]
%     - 输出图像：uint8（rgb 或 gray），可直接 imshow / imwrite
%
%   设计目的：把算法逻辑与 App 界面解耦，便于独立测试与复用。
%   原课程设计 app1.mlapp 中 CLAHE / 伪彩 / Canny 逻辑被重复实现两次，
%   本文件将其统一为单一实现，并补齐设计中承诺但未落地的 FFT 频谱功能。
%
%   例：
%     out = imageAlgorithms.clahe(imread('photo.jpg'), 0.02, [8 8]);
%     spec = imageAlgorithms.fftSpectrum(imread('photo.jpg'), true);

    methods (Static)

        function out = toGray(img)
            %TOGRAY 转灰度，兼容 rgb / gray / double / uint8
            img = imageAlgorithms.toUint8(img);
            if ndims(img) == 3
                out = rgb2gray(img);
            else
                out = img;
            end
        end

        function out = toUint8(img)
            %TOUINT8 统一转换为 uint8（double 按 [0,1] 解释）
            if isa(img, 'double')
                if max(img(:)) <= 1
                    out = im2uint8(img);
                else
                    out = im2uint8(mat2gray(img));
                end
            elseif isa(img, 'uint16')
                out = im2uint8(img);
            else
                out = img;
            end
        end

        function out = clahe(img, clipLimit, numTiles)
            %CLAHE LAB 空间限制对比度自适应直方图均衡
            %   clipLimit 默认 0.02；numTiles 默认 [8 8]
            if nargin < 2 || isempty(clipLimit), clipLimit = 0.02; end
            if nargin < 3 || isempty(numTiles),  numTiles = [8 8];   end
            img = imageAlgorithms.toUint8(img);
            if ndims(img) == 3
                lab = rgb2lab(img);
                L = lab(:,:,1) / 100;
                L = adapthisteq(L, 'NumTiles', numTiles, 'ClipLimit', clipLimit);
                lab(:,:,1) = L * 100;
                out = imageAlgorithms.toUint8(lab2rgb(lab));
            else
                out = adapthisteq(img, 'NumTiles', numTiles, 'ClipLimit', clipLimit);
            end
        end

        function out = pseudoColor(img, alpha, cmapName)
            %PSEUDOCOLOR 伪彩色映射 + 与灰度图的可调混合
            %   alpha=1 纯伪彩；alpha=0 纯灰度
            %   修复原实现 ind2rgb(gray, jet(256)) 的索引越界隐患：
            %   改用 gray2ind 生成合法 1-based 索引。
            if nargin < 2 || isempty(alpha),   alpha = 1;       end
            if nargin < 3 || isempty(cmapName), cmapName = 'jet'; end
            alpha = max(0, min(1, alpha));
            gray = imageAlgorithms.toGray(img);
            [idx, ~] = gray2ind(gray, 256);
            cmap = feval(cmapName, 256);
            pseudo = ind2rgb(double(idx) + 1, cmap);
            if alpha < 1
                g = repmat(im2double(gray), [1 1 3]);
                pseudo = alpha * pseudo + (1 - alpha) * g;
            end
            out = imageAlgorithms.toUint8(pseudo);
        end

        function out = cannyEdges(img, threshold)
            %CANNYEDGES Canny 边缘提取，输出黑底白边 uint8
            %   threshold 为空时用 MATLAB 自动阈值
            gray = imageAlgorithms.toGray(img);
            if nargin < 2 || isempty(threshold)
                bw = edge(gray, 'Canny');
            else
                bw = edge(gray, 'Canny', threshold);
            end
            out = im2uint8(bw);
        end

        function [spec, magnitudeDb] = fftSpectrum(img, logScale)
            %FFTSPECTRUM 二维 FFT 频谱可视化（补齐原设计缺失功能）
            %   spec: uint8 频谱图，可直接 imshow
            %   magnitudeDb: 归一化前的对数幅值（double），便于定量分析
            if nargin < 2, logScale = true; end
            gray = imageAlgorithms.toGray(img);
            F = fft2(im2double(gray));
            Fs = fftshift(F);
            mag = abs(Fs);
            if logScale
                magnitudeDb = log(1 + mag);
            else
                magnitudeDb = mag;
            end
            spec = im2uint8(mat2gray(magnitudeDb));
        end

        function out = gaussianBlur(img, sigma)
            %GAUSSIANBLUR 高斯平滑，sigma 默认 1
            if nargin < 2 || isempty(sigma), sigma = 1; end
            img = imageAlgorithms.toUint8(img);
            out = imgaussfilt(img, sigma);
        end

        function out = sharpen(img, amount, sigma)
            %SHARPEN Unsharp Mask 锐化
            %   amount 默认 1（强度）；sigma 默认 1（模糊半径）
            if nargin < 2 || isempty(amount), amount = 1; end
            if nargin < 3 || isempty(sigma),  sigma  = 1; end
            d = im2double(imageAlgorithms.toUint8(img));
            blur = imgaussfilt(d, sigma);
            out = imageAlgorithms.toUint8(d + amount * (d - blur));
        end

        function [out, thresh] = otsuThreshold(img)
            %OTSUTHRESHOLD Otsu 自动阈值二值化
            gray = imageAlgorithms.toGray(img);
            thresh = graythresh(gray);
            out = im2uint8(imbinarize(gray, thresh));
        end

        function [counts, centers] = histogramData(img, numBins)
            %HISTOGRAMDATA 归一化灰度直方图数据（用于 App 绘图）
            if nargin < 2 || isempty(numBins), numBins = 256; end
            gray = imageAlgorithms.toGray(img);
            [counts, centers] = imhist(gray, numBins);
            counts = counts / sum(counts);
        end

        function surface = grayscaleSurface(img, gridSize)
            %GRAYSCALESURFACE 灰度矩阵降采样，供 surf 三维渲染
            if nargin < 2 || isempty(gridSize), gridSize = 200; end
            gray = imageAlgorithms.toGray(img);
            surface = im2double(imresize(gray, [gridSize gridSize]));
        end

        function report = selfTest()
            %SELFTEST 无图形界面的算法自测，返回各算法的输出摘要
            img = imread('peppers.png');
            report = struct();
            report.clahe      = imageAlgorithms.describe(imageAlgorithms.clahe(img, 0.02, [8 8]));
            report.pseudo     = imageAlgorithms.describe(imageAlgorithms.pseudoColor(img, 0.7, 'jet'));
            report.canny      = imageAlgorithms.describe(imageAlgorithms.cannyEdges(img, [0.05 0.2]));
            report.fft        = imageAlgorithms.describe(imageAlgorithms.fftSpectrum(img, true));
            report.gaussian   = imageAlgorithms.describe(imageAlgorithms.gaussianBlur(img, 1.5));
            report.sharpen    = imageAlgorithms.describe(imageAlgorithms.sharpen(img, 1, 1));
            [~, report.otsuThresh] = imageAlgorithms.otsuThreshold(img);
            [~, ~] = imageAlgorithms.histogramData(img, 256);
        end

        function s = describe(img)
            %DESCRIBE 生成图像摘要字符串（测试辅助）
            s = sprintf('%dx%dx%d %s [%d %d]', ...
                size(img,1), size(img,2), size(img,3), class(img), ...
                min(img(:)), max(img(:)));
        end
    end
end
