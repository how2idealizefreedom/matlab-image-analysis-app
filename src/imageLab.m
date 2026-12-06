classdef imageLab < matlab.apps.AppBase
%IMAGELAB 交互式图像分析实验室（模块化重构版）
%
%   相比课程设计原版 app1.mlapp 的改进：
%     1. 算法逻辑抽离到 imageAlgorithms，本文件只负责 UI 与调度
%     2. 新增 FFT 频域分析、高斯滤波、Unsharp 锐化、Otsu 阈值
%     3. 新增实时灰度直方图，参数滑块随算法动态改变含义
%     4. 统一 applyAlgorithm 入口，消除原版两处重复实现
%     5. 深色专业界面 + uigridlayout 自适应布局，替代硬编码坐标
%
%   运行：
%     >> addpath('src'); imageLab
%
%   依赖：Image Processing Toolbox

    properties (Access = public)
        UIFigure          matlab.ui.Figure
        TabGroup          matlab.ui.container.TabGroup
        TabEnhance        matlab.ui.container.Tab
        TabSegment        matlab.ui.container.Tab
        TabSurface        matlab.ui.container.Tab

        Btn_Load          matlab.ui.control.Button
        Btn_Reset         matlab.ui.control.Button
        Btn_Export        matlab.ui.control.Button
        Lbl_Status        matlab.ui.control.Label

        AlgoDropDown      matlab.ui.control.DropDown
        ParamSlider       matlab.ui.control.Slider
        Lbl_Param         matlab.ui.control.Label
        Lbl_ParamValue    matlab.ui.control.Label
        CmapDropDown      matlab.ui.control.DropDown
        Btn_Apply         matlab.ui.control.Button

        UIAxes_Original   matlab.ui.control.UIAxes
        UIAxes_Result     matlab.ui.control.UIAxes
        UIAxes_FFT        matlab.ui.control.UIAxes
        UIAxes_Hist       matlab.ui.control.UIAxes

        UIAxes_SegMain    matlab.ui.control.UIAxes
        UIAxes_SegCrop    matlab.ui.control.UIAxes
        Btn_ROI           matlab.ui.control.Button

        UIAxes_3D         matlab.ui.control.UIAxes
        GridDropDown      matlab.ui.control.DropDown
        Cmap3DDropDown    matlab.ui.control.DropDown
        Btn_3D            matlab.ui.control.Button
    end

    properties (Access = private)
        ImgOriginal       % uint8 原图
        ImgCurrent        % uint8 当前结果
        CurrentAlgo       char
        currentROI        % ROI 对象句柄
    end

    methods (Access = private)

        % ---------- 统一调度：所有算法只走这一个入口 ----------
        function applyAlgorithm(app)
            if isempty(app.ImgOriginal)
                app.setStatus('请先导入图像');
                return;
            end
            algo = app.AlgoDropDown.Value;
            v = app.ParamSlider.Value;   % 0-100
            try
                switch algo
                    case 'CLAHE 对比度增强'
                        clip = 0.01 + (v/100) * 0.19;
                        app.ImgCurrent = imageAlgorithms.clahe(app.ImgOriginal, clip, [8 8]);
                        app.updateFFT(false);
                    case '伪彩色映射'
                        app.ImgCurrent = imageAlgorithms.pseudoColor( ...
                            app.ImgOriginal, v/100, app.CmapDropDown.Value);
                        app.updateFFT(false);
                    case 'Canny 边缘提取'
                        t = 0.05 + (v/100) * 0.8;
                        app.ImgCurrent = imageAlgorithms.cannyEdges( ...
                            app.ImgOriginal, [t*0.4 t]);
                        app.updateFFT(false);
                    case '高斯平滑'
                        sigma = 0.5 + (v/100) * 4.5;
                        app.ImgCurrent = imageAlgorithms.gaussianBlur(app.ImgOriginal, sigma);
                        app.updateFFT(false);
                    case 'Unsharp 锐化'
                        amount = (v/100) * 3;
                        app.ImgCurrent = imageAlgorithms.sharpen(app.ImgOriginal, amount, 1);
                        app.updateFFT(false);
                    case 'Otsu 自动阈值'
                        [app.ImgCurrent, t] = imageAlgorithms.otsuThreshold(app.ImgOriginal);
                        app.setStatus(sprintf('Otsu 阈值 = %.3f', t));
                        app.updateFFT(false);
                    case 'FFT 频域分析'
                        [spec, ~] = imageAlgorithms.fftSpectrum(app.ImgOriginal, true);
                        app.ImgCurrent = spec;
                        app.updateFFT(true);
                end
                imshow(app.ImgCurrent, 'Parent', app.UIAxes_Result);
                title(app.UIAxes_Result, ['结果：' algo]);
                app.updateHistogram();
                if ~strcmp(algo, 'Otsu 自动阈值')
                    app.setStatus(['已应用：' algo]);
                end
            catch ME
                uialert(app.UIFigure, ['处理失败：' ME.message], '算法错误', 'Icon', 'error');
            end
        end

        function updateFFT(app, fromSpectrum)
            % 在 FFT 子图显示原图频谱（供非 FFT 算法参考）
            if isempty(app.ImgOriginal), return; end
            [spec, ~] = imageAlgorithms.fftSpectrum(app.ImgOriginal, true);
            imagesc(app.UIAxes_FFT, spec);
            colormap(app.UIAxes_FFT, 'gray');
            axis(app.UIAxes_FFT, 'off');
            if fromSpectrum
                title(app.UIAxes_FFT, 'FFT 频谱（对数幅值）');
            else
                title(app.UIAxes_FFT, '原图 FFT 频谱（参考）');
            end
        end

        function updateHistogram(app)
            if isempty(app.ImgCurrent), return; end
            [c, centers] = imageAlgorithms.histogramData(app.ImgCurrent, 256);
            bar(app.UIAxes_Hist, centers, c, 'BarWidth', 1, ...
                'FaceColor', [0.35 0.65 0.95], 'EdgeColor', 'none');
            xlim(app.UIAxes_Hist, [0 255]);
            title(app.UIAxes_Hist, '结果灰度直方图');
            grid(app.UIAxes_Hist, 'on');
        end

        function setStatus(app, msg)
            app.Lbl_Status.Text = ['状态：' msg];
        end

        function syncParamLabel(app)
            switch app.AlgoDropDown.Value
                case 'CLAHE 对比度增强'
                    app.Lbl_Param.Text = '裁剪限幅';
                case '伪彩色映射'
                    app.Lbl_Param.Text = '混合强度';
                case 'Canny 边缘提取'
                    app.Lbl_Param.Text = '边缘阈值';
                case '高斯平滑'
                    app.Lbl_Param.Text = '模糊半径';
                case 'Unsharp 锐化'
                    app.Lbl_Param.Text = '锐化强度';
                case 'Otsu 自动阈值'
                    app.Lbl_Param.Text = '（自动）';
                case 'FFT 频域分析'
                    app.Lbl_Param.Text = '（无需参数）';
            end
            app.Lbl_ParamValue.Text = sprintf('%d', round(app.ParamSlider.Value));
        end

        % ---------- 回调 ----------
        function onLoad(app, ~, ~)
            [file, path] = uigetfile({'*.jpg;*.png;*.bmp;*.tif', '图像文件 (*.jpg,*.png,*.bmp,*.tif)'});
            if isequal(file, 0), return; end
            try
                app.ImgOriginal = imread(fullfile(path, file));
                app.ImgCurrent  = app.ImgOriginal;
                imshow(app.ImgOriginal, 'Parent', app.UIAxes_Original);
                title(app.UIAxes_Original, ['原始图像：' file]);
                imshow(app.ImgCurrent, 'Parent', app.UIAxes_Result);
                title(app.UIAxes_Result, '结果（未处理）');
                app.updateFFT(false);
                app.updateHistogram();
                app.setStatus(['已载入 ' file]);
            catch ME
                uialert(app.UIFigure, ['读取失败：' ME.message], '错误', 'Icon', 'error');
            end
        end

        function onReset(app, ~, ~)
            if isempty(app.ImgOriginal)
                app.setStatus('没有可恢复的原图');
                return;
            end
            app.ImgCurrent = app.ImgOriginal;
            imshow(app.ImgCurrent, 'Parent', app.UIAxes_Result);
            title(app.UIAxes_Result, '结果（已恢复原图）');
            app.updateHistogram();
            app.setStatus('已恢复原图');
        end

        function onExport(app, ~, ~)
            if isempty(app.ImgCurrent)
                uialert(app.UIFigure, '没有可导出的结果，请先导入并处理图像。', ...
                    '提示', 'Icon', 'warning');
                return;
            end
            [file, path] = uiputfile({ ...
                '*.png', 'PNG (*.png)'; '*.jpg', 'JPEG (*.jpg)'; '*.bmp', 'BMP (*.bmp)'}, ...
                '保存处理结果', 'ImageLab_Result.png');
            if isequal(file, 0), return; end
            try
                imwrite(app.ImgCurrent, fullfile(path, file));
                app.setStatus(['已导出：' file]);
            catch ME
                uialert(app.UIFigure, ['保存失败：' ME.message], '错误', 'Icon', 'error');
            end
        end

        function onAlgoChange(app, src, ~)
            app.CurrentAlgo = src.Value;
            app.CmapDropDown.Enable = 'on';
            app.syncParamLabel();
            app.applyAlgorithm();
        end

        function onParamChange(app, src, ~)
            app.Lbl_ParamValue.Text = sprintf('%d', round(src.Value));
            drawnow limitrate;
            app.applyAlgorithm();
        end

        function onApply(app, ~, ~)
            app.applyAlgorithm();
        end

        function onROI(app, ~, ~)
            if isempty(app.ImgOriginal)
                uialert(app.UIFigure, '请先导入图像！', '提示', 'Icon', 'warning');
                return;
            end
            disableDefaultInteractivity(app.UIAxes_SegMain);
            imshow(app.ImgOriginal, 'Parent', app.UIAxes_SegMain);
            title(app.UIAxes_SegMain, '拖动红框实时提取轮廓');
            try
                if ~isempty(app.currentROI) && isvalid(app.currentROI)
                    delete(app.currentROI);
                end
                app.currentROI = drawrectangle(app.UIAxes_SegMain, ...
                    'Label', 'ROI', 'Color', [1 0.3 0.3], 'LineWidth', 2);
                app.updateROICrop(app.currentROI.Position);
                addlistener(app.currentROI, 'MovingROI', ...
                    @(~, ev) app.updateROICrop(ev.CurrentPosition));
                app.setStatus('ROI 已就绪，拖动或缩放红框');
            catch
                app.setStatus('已取消框选');
            end
        end

        function updateROICrop(app, pos)
            pos = max(round(pos), [1 1 1 1]);
            cropped = imcrop(app.ImgOriginal, pos);
            if isempty(cropped), return; end
            edgeCrop = imageAlgorithms.cannyEdges(cropped, []);
            imshow(edgeCrop, 'Parent', app.UIAxes_SegCrop);
            title(app.UIAxes_SegCrop, 'ROI 实时轮廓提取');
        end

        function on3D(app, ~, ~)
            if isempty(app.ImgOriginal)
                uialert(app.UIFigure, '请先导入图像！', '提示', 'Icon', 'warning');
                return;
            end
            N = str2double(app.GridDropDown.Value);
            S = imageAlgorithms.grayscaleSurface(app.ImgOriginal, N);
            cla(app.UIAxes_3D);
            surf(app.UIAxes_3D, S, 'EdgeColor', 'none');
            colormap(app.UIAxes_3D, app.Cmap3DDropDown.Value);
            view(app.UIAxes_3D, -37.5, 30);
            axis(app.UIAxes_3D, 'tight');
            grid(app.UIAxes_3D, 'on');
            title(app.UIAxes_3D, '图像灰度三维地貌');
            xlabel(app.UIAxes_3D, 'X'); ylabel(app.UIAxes_3D, 'Y'); zlabel(app.UIAxes_3D, '灰度');
            enableDefaultInteractivity(app.UIAxes_3D);
            app.setStatus(sprintf('3D 地貌已生成 (%dx%d)', N, N));
        end

        % ---------- 组件创建 ----------
        function createComponents(app)
            app.UIFigure = uifigure('Visible', 'off');
            app.UIFigure.Name = 'ImageLab · 交互式图像分析';
            app.UIFigure.Position = [80 60 1240 820];
            app.UIFigure.Color = [0.09 0.10 0.13];

            G = uigridlayout(app.UIFigure, [2 1]);
            G.RowHeight = {44, '1x'};
            G.ColumnWidth = {'1x'};
            G.Padding = [10 10 10 10];
            G.RowSpacing = 8;

            % ---- 顶部工具栏 ----
            bar = uipanel(G, 'BorderType', 'none');
            bar.Layout.Row = 1; bar.Layout.Column = 1;
            bar.BackgroundColor = [0.09 0.10 0.13];
            bg = uigridlayout(bar, [1 5]);
            bg.ColumnWidth = {110, 90, 90, '1x', 240};
            bg.Padding = [0 0 0 0];

            app.Btn_Load = uibutton(bg, 'push', 'Text', '导入图像');
            app.Btn_Load.ButtonPushedFcn = @(s,e) app.onLoad(s,e);
            app.Btn_Reset = uibutton(bg, 'push', 'Text', '恢复原图');
            app.Btn_Reset.ButtonPushedFcn = @(s,e) app.onReset(s,e);
            app.Btn_Export = uibutton(bg, 'push', 'Text', '导出结果');
            app.Btn_Export.ButtonPushedFcn = @(s,e) app.onExport(s,e);
            app.Lbl_Status = uilabel(bg, 'Text', '状态：等待导入图像', ...
                'FontColor', [0.75 0.78 0.85], 'HorizontalAlignment', 'left');
            uilabel(bg, 'Text', 'ImageLab  ·  MATLAB App Designer', ...
                'FontColor', [0.55 0.60 0.70], 'HorizontalAlignment', 'right');

            % ---- TabGroup ----
            app.TabGroup = uitabgroup(G);
            app.TabGroup.Layout.Row = 2; app.TabGroup.Layout.Column = 1;

            app.TabEnhance = uitab(app.TabGroup, 'Title', '智能增强与频域');
            app.TabSegment = uitab(app.TabGroup, 'Title', '交互分割');
            app.TabSurface = uitab(app.TabGroup, 'Title', '3D 地貌');

            app.buildEnhanceTab();
            app.buildSegmentTab();
            app.buildSurfaceTab();

            app.syncParamLabel();
            app.UIFigure.Visible = 'on';
        end

        function styleAxes(app, ax, t)
            ax.Color = [0.13 0.14 0.18];
            ax.XColor = [0.55 0.58 0.65];
            ax.YColor = [0.55 0.58 0.65];
            ax.ZColor = [0.55 0.58 0.65];
            ax.FontColor = [0.85 0.87 0.92];
            ax.FontSize = 10;
            title(ax, t, 'Color', [0.92 0.94 0.98]);
        end

        function buildEnhanceTab(app)
            g = uigridlayout(app.TabEnhance, [2 3]);
            g.ColumnWidth = {'1x', '1x', 270};
            g.RowHeight = {'1x', '1x'};
            g.Padding = [8 8 8 8];

            app.UIAxes_Original = uiaxes(g);
            app.UIAxes_Original.Layout.Row = 1; app.UIAxes_Original.Layout.Column = 1;
            app.styleAxes(app.UIAxes_Original, '原始图像');

            app.UIAxes_Result = uiaxes(g);
            app.UIAxes_Result.Layout.Row = 1; app.UIAxes_Result.Layout.Column = 2;
            app.styleAxes(app.UIAxes_Result, '处理结果');

            app.UIAxes_FFT = uiaxes(g);
            app.UIAxes_FFT.Layout.Row = 2; app.UIAxes_FFT.Layout.Column = 1;
            app.styleAxes(app.UIAxes_FFT, 'FFT 频谱');

            app.UIAxes_Hist = uiaxes(g);
            app.UIAxes_Hist.Layout.Row = 2; app.UIAxes_Hist.Layout.Column = 2;
            app.styleAxes(app.UIAxes_Hist, '灰度直方图');

            p = uipanel(g, 'Title', '算法控制台');
            p.Layout.Row = [1 2]; p.Layout.Column = 3;
            p.BackgroundColor = [0.12 0.13 0.17];
            p.FontColor = [0.90 0.92 0.96];
            cp = uigridlayout(p, [7 2]);
            cp.RowHeight = {24, 24, 24, 24, 24, 30, 30};
            cp.ColumnWidth = {88, '1x'};
            cp.Padding = [10 10 10 10];

            uilabel(cp, 'Text', '算法', 'FontColor', [0.85 0.87 0.92]);
            app.AlgoDropDown = uidropdown(cp, 'Items', { ...
                'CLAHE 对比度增强', '伪彩色映射', 'Canny 边缘提取', ...
                '高斯平滑', 'Unsharp 锐化', 'Otsu 自动阈值', 'FFT 频域分析'});
            app.AlgoDropDown.ValueChangedFcn = @(s,e) app.onAlgoChange(s,e);

            uilabel(cp, 'Text', '色图', 'FontColor', [0.85 0.87 0.92]);
            app.CmapDropDown = uidropdown(cp, 'Items', ...
                {'jet','parula','hot','cool','winter','gray'});

            app.Lbl_Param = uilabel(cp, 'Text', '参数', 'FontColor', [0.85 0.87 0.92]);
            app.ParamSlider = uislider(cp, 'Limits', [0 100], 'Value', 30);
            app.ParamSlider.ValueChangedFcn = @(s,e) app.onParamChange(s,e);

            uilabel(cp, 'Text', '当前值', 'FontColor', [0.85 0.87 0.92]);
            app.Lbl_ParamValue = uilabel(cp, 'Text', '30', 'FontColor', [0.55 0.85 0.95]);

            app.Btn_Apply = uibutton(cp, 'push', 'Text', '应用算法');
            app.Btn_Apply.Layout.Row = 6; app.Btn_Apply.Layout.Column = [1 2];
            app.Btn_Apply.ButtonPushedFcn = @(s,e) app.onApply(s,e);

            uilabel(cp, 'Text', '拖动滑块实时预览 · FFT 图始终显示原图频谱', ...
                'FontColor', [0.55 0.60 0.70], 'FontSize', 9);
        end

        function buildSegmentTab(app)
            g = uigridlayout(app.TabSegment, [2 2]);
            g.ColumnWidth = {'1x', '1x'};
            g.RowHeight = {'1x', 46};
            g.Padding = [8 8 8 8];

            app.UIAxes_SegMain = uiaxes(g);
            app.UIAxes_SegMain.Layout.Row = 1; app.UIAxes_SegMain.Layout.Column = 1;
            app.styleAxes(app.UIAxes_SegMain, '原图 · 拖动红框');

            app.UIAxes_SegCrop = uiaxes(g);
            app.UIAxes_SegCrop.Layout.Row = 1; app.UIAxes_SegCrop.Layout.Column = 2;
            app.styleAxes(app.UIAxes_SegCrop, 'ROI 实时轮廓');

            app.Btn_ROI = uibutton(g, 'push', 'Text', '开始交互框选');
            app.Btn_ROI.Layout.Row = 2; app.Btn_ROI.Layout.Column = [1 2];
            app.Btn_ROI.ButtonPushedFcn = @(s,e) app.onROI(s,e);
        end

        function buildSurfaceTab(app)
            g = uigridlayout(app.TabSurface, [2 1]);
            g.RowHeight = {'1x', 52};
            g.Padding = [8 8 8 8];

            app.UIAxes_3D = uiaxes(g);
            app.UIAxes_3D.Layout.Row = 1; app.UIAxes_3D.Layout.Column = 1;
            app.styleAxes(app.UIAxes_3D, '图像灰度三维地貌');

            bar = uigridlayout(g, [1 4]);
            bar.Layout.Row = 2; bar.Layout.Column = 1;
            bar.ColumnWidth = {130, 130, 150, '1x'};
            bar.Padding = [0 0 0 0];

            uilabel(bar, 'Text', '网格分辨率', 'FontColor', [0.85 0.87 0.92], ...
                'HorizontalAlignment', 'right');
            app.GridDropDown = uidropdown(bar, 'Items', {'100','150','200','300','400'});
            app.GridDropDown.Value = '200';

            app.Cmap3DDropDown = uidropdown(bar, ...
                'Items', {'parula','jet','hot','turbo','viridis'});

            app.Btn_3D = uibutton(bar, 'push', 'Text', '生成 3D 地貌图');
            app.Btn_3D.ButtonPushedFcn = @(s,e) app.on3D(s,e);
        end
    end

    methods (Access = public)
        function app = imageLab()
            createComponents(app);
            registerApp(app, app.UIFigure);
            if nargout == 0
                clear app;
            end
        end

        function delete(app)
            if isvalid(app.UIFigure)
                delete(app.UIFigure);
            end
        end
    end
end
