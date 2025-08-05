%% PDF_Tracker Mk7 
% Mk1: 直接使用眼动仪高亮文本
% Mk2: 行锁定，支持线性阅读
% Mk3: 标点符号高亮
% Mk4: 双击重定位 
% Mk5: 激活换行监测 + Y轴脱离跳行自动识别
% Mk6: LLM辅助重定位 
% Mk7: Y轴bias根据当前正常阅读line实时修正
clear
PDF_Renderer
global click_time click_x click_y double_click;
PDF_Tobii_Init

my_eyetracker.stop_gaze_data()

pTime=   40    /1000;
% wordCount;
wordLoc=[(wordBox(:,3)+wordBox(:,4))/2,(wordBox(:,1)+wordBox(:,2))/2];
wordRead=zeros(wordCount,1);
%% GPT-API
pyenv('Version','C:\Users\sewad\AppData\Local\anaconda3\envs\pdf\python.exe');
pyrun('from openai import OpenAI')
pyrun('client = OpenAI()')
arg_sys = strcat('''','Here is a reading material:[', strrep(txt, '''', ''''''),']','''');
%% 默认从第一行开始读
currentLine=1;
currentLine0=currentLine;
x1=leftBound-20; x2=leftBound-5; y1=lineLoc(currentLine); y2=lineLoc(currentLine);
line_visual = plot([x1,x2],[y1,y2],'r',LineWidth=3);
lineRead=0;%zeros(lineCount,1);
lineFinishBound=(rightBound-leftBound)*4/5+leftBound;
lineStartBound=(rightBound-leftBound)*1/4+leftBound;
lineProgress=leftBound;
x2=leftBound;
%% 准备记录Gaze轨迹
record=-ones(0,3); %时间，gaze_x，gaze_y, cursor_x,_cursor_y
%% Gaze误差估计
GazeErrorRange=80;
deviating=0;
deviated=0;
dev_start_time=0;
dev_z_cut=0;
% gaze_Y_bias=zeros(lineCount,1);
bias_k=1;
bias_b=0;
lineDevTrigger=1;
raw_gaze_Y_trace=[];
bias_data=[];
inertia=.8;
%% 主循环
o0=0;
gaze=[leftBound,lineLoc(1)];
% PDF_data=zeros(10000,6);
t0=now;
print_or_not = 1;
punct_candidate=zeros(size(punct_list,1),1); %以Error range为半径的trace途径的标点符号候选
punct_cand_score_list=zeros(size(punct_list,1),1); %每个候选的评分
%% 首先把每个句号问号叹号高亮出来
for o0=1:size(punct_list,1)
    x1=punct_list(o0,1); x2=x1+lineHeight; y1=lineBox(punct_list(o0,3),1); y2=lineBox(punct_list(o0,3),2); 
    eval(strcat('highLight',num2str(currentLine),'=fill([x1,x2,x2,x1],[y1,y1,y2,y2],''y'',''facealpha'',0.33);'))
    eval(strcat('set(highLight',num2str(currentLine),',{''LineStyle''},{''none''})')) %设置颜色和线宽
end
%% 主循环
while 1
    o0=o0+1;
    if print_or_not
        disp('======================')
        fprintf('Round %d, deviated: %d, deviating: %d, dev-z-cut: %d \n',o0,deviated,deviating,dev_z_cut)
    end
%     currentLine
    %% 光标位置
    cursorLoc= get(0, 'PointerLocation')*1.25;
    %% Tobii API
    gazeData=my_eyetracker.get_gaze_data();
    [m,n]=size(gazeData);
    leftGaze=0; rightGaze=0;
    if m
%         gaze(1).SystemTimeStamp
        leftValid=gazeData(m).LeftEye.GazePoint.Validity.value;
        rightValid=gazeData(m).RightEye.GazePoint.Validity.value;
        validNum=0;
        if leftValid
            leftGaze=gazeData(m).LeftEye.GazePoint.OnDisplayArea;
            validNum=validNum+1;
        end
        if rightValid
            rightGaze=gazeData(m).RightEye.GazePoint.OnDisplayArea;
            validNum=validNum+1;
        end
        if validNum==2
            %% Tobii 结果可用，继续tracking
            gaze0 = gaze;
            raw_gaze=(leftGaze+rightGaze)/validNum;
            raw_gaze = [0,1080] + raw_gaze.*[1920,-1080];
            % 保存原始gaze以供实时修正bias
            raw_gaze = double(raw_gaze);
            gaze = double(raw_gaze);
            % 修正bias
            gaze(2) = gaze(2)*bias_k + bias_b;
            gaze = gaze0*inertia + gaze*(1-inertia);
            record=[record;[(now-t0)*100000,double(gaze),cursorLoc]];
            if print_or_not 
                fprintf('Gaze location: [ %6.2f , %6.2f ]\n',gaze(1),gaze(2))
            end
            if exist('gaze_bubble') 
                delete(gaze_bubble)
            end
            %% gaze可视化
            gaze_bubble = scatter(gaze(1),gaze(2),GazeErrorRange*72*0.8,'red');
            gaze_bubble.MarkerEdgeAlpha = 0.5; % Set edge transparency
            %% line可视化
            if currentLine~=currentLine0
                delete(line_visual)
                x1=leftBound-20; x2=leftBound-5; y1=lineLoc(currentLine); y2=lineLoc(currentLine);
                line_visual = plot([x1,x2],[y1,y2],'r',LineWidth=3);
            end
            currentLine0 = currentLine;
            %% 若双击，则重新定位tracking起点
            if double_click
                % 查找双击落在哪个line内
                click_line = sum((click_y>=lineBox(:,1)).*(click_y<=lineBox(:,2)).*(1:lineCount).');
                if click_line
                    % 查找双击落在哪个word box内
                    BoxInLine = wordBoxInLine{click_line};
                    click_word = sum((click_x>=BoxInLine(:,3)).*(click_x<=BoxInLine(:,4)).*(1:size(BoxInLine,1)).');
                    if click_word %确认双击落在某word box内，双击有效
                        disp('Relocating')
                        deviating=0;
                        deviated=0;
                        currentLine=click_line;
                        wordBoxInCurrentLine=wordBoxInLine{currentLine};
                        lineProgress=wordBoxInCurrentLine(click_word,3);
                        lineRead=0;
                        beep
                    end
                end
                double_click=0;
            end
            %% 若Y坐标脱离当前行范围太久，则判定为跳行
            if ~deviated && currentLine~=1
                if gaze(2)>lineBox(currentLine,2)+GazeErrorRange*lineDevTrigger || gaze(2)<lineBox(currentLine,1)-GazeErrorRange*lineDevTrigger
                    if ~deviating
                        dev_start_time=now;
                        dev_gaze_trace=[];
                        txt_id_on_dev = currentTxtId;
                        disp('start deviating')
                    end
                    raw_gaze_Y_trace=[]; %deviating，清空raw_gaze记录
                    disp('keep deviating')
                    deviating=deviating+1;
                    % (now-dev_start_time)*100000
                else
                    disp('stop deviating')
                    deviated=0;
                    deviating=0;
                    dev_z_cut=0;
                    punct_candidate=zeros(size(punct_list,1),1); %以Error range为半径的trace途径的标点符号候选
                    punct_cand_score_list=zeros(size(punct_list,1),1); %每个候选的评分
                end
            end
            if deviating && ~deviated && (now-dev_start_time)*100000>2 %确认脱离当前行，准备跳行重定位
                deviated=1;
                lineRead=0;
                raw_gaze_Y_trace=[]; %deviate，清空raw_gaze记录
                disp('deviate confirmed')
                % currentLine=0;
            end
            if deviating && ~dev_z_cut %准备重定位：在Z-cut发生之前记录Gaze轨迹
                if ~lineRead
                    disp('recording trace during deviate and before Z-cut')
                    dev_gaze_trace=[dev_gaze_trace;double(gaze)];
                    punct_candidate = punct_candidate + (norms(punct_list(:,1:2)-gaze) < 1.25*GazeErrorRange) + (norms(punct_list(:,1:2)+[GazeErrorRange,0]-gaze) < 1.25*GazeErrorRange);
                    if gaze(1)>lineFinishBound && sum(punct_candidate)
                        lineRead=1;
                    end
                else
                    if gaze(1)<lineStartBound && sum(punct_candidate)
                        disp('Z-cut')
                        lineRead=0;
                        dev_z_cut=1;
                    end
                end
                raw_gaze_Y_trace=[]; %deviating，清空raw_gaze记录
            end
            if deviated && dev_z_cut
        % Z-cut完成，开始匹配，在轨迹周边误差估计范围内搜寻标点符号候选，使用LLM判断从哪个标点开始继续Tracking
                deviated=0;
                assert(sum(punct_candidate>0)>0)
                if sum(punct_candidate>0)>1
            % 首先排除最后的句号
                    if punct_list(size(punct_list,1),4)==N
                        punct_candidate(size(punct_list,1))=0;
                    end
            % 取最大的三个进行打分筛选
                    [a,b]=sort(punct_candidate);
                    punct_candidate(b(1:(length(b)-3)))=0;
                    LLM_options={''};
                    LLM_option_count=0;
                    N_trace=size(dev_gaze_trace,1);
                    candidate_list=[];
                    for o2=1:size(punct_candidate,1)
                        if punct_candidate(o2)>0
                            candidate_list=[candidate_list,o2];
                            LLM_option_count=LLM_option_count+1;
                            if o2 ~= size(punct_candidate,1) 
                                LLM_options{LLM_option_count} = txt((punct_list(o2,4)+1):punct_list(o2+1,4));
                            else
                                LLM_options{LLM_option_count} = txt((punct_list(o2,4)+1):N);
                            end
                            LLM_options{LLM_option_count} = strrep(LLM_options{LLM_option_count}, '''', '''''');
                            x1=punct_list(o2,1);
                            x2=lineFinishBound;
                            y=punct_list(o2,2);
                            for o3=1:N_trace
                                if dev_gaze_trace(o3,1)<x1
                                    punct_score=(GazeErrorRange - norm(dev_gaze_trace(o3,:)-[x1,y]))/GazeErrorRange;
                                end
                                if dev_gaze_trace(o3,1)>=x1 && dev_gaze_trace(o3,1)<=x2
                                    punct_score=(GazeErrorRange - abs(dev_gaze_trace(o3,2)-y))/GazeErrorRange;
                                end
                                if dev_gaze_trace(o3,1)>x2
                                    punct_score=(GazeErrorRange - norm(dev_gaze_trace(o3,:)-[x2,y]))/GazeErrorRange;
                                end
                                punct_score=max(punct_score,0);
                                punct_cand_score_list(o2)=punct_cand_score_list(o2)+punct_score;
                            end
                        end
                    end
                    punct_cand_score_list = punct_cand_score_list/N_trace;
    
                    % LLM
                    assert(LLM_option_count>1)
                    txt_id_on_dev=txt_id_on_dev+10;
                    while txt_id_on_dev<N && txt(txt_id_on_dev)~=' '
                        txt_id_on_dev=txt_id_on_dev+1;
                    end
                    LLM_history = strcat( txt( ...
                        (punct_list(sum(txt_id_on_dev >= punct_list(:,4)),4)+1) ...
                        : ...
                        min(txt_id_on_dev,N)  ...
                    ) , '...');
                    LLM_history = strrep(LLM_history, '''', '''''');
                    %% 准备LLM输入
                    arg_user = strcat( ...
                        '''', ...
                        'The user was just reading: [', ...
                        LLM_history, ...
                        ']. The user is now reading somewhere else, in order to review certain details. Here are', 32, ...
                        num2str(LLM_option_count), ...
                        ' possible options that the user is going to read next:' ...
                    );
                    for o2=1:LLM_option_count
                        arg_user=strcat(arg_user, 32, 'Option',num2str(o2), ': [', LLM_options{o2},'];',32);
                    end
                    arg_user=strcat(arg_user,'. Based on the context, and the logic relationship between the paragraphs, which option do you think is most likely to be read next by the user? Answer the option, in one single number ONLY.','''');
                    %% 访问LLM
                    pyrun(strcat(['' ...
                        'completion = client.chat.completions.create(' ...
                        'model="gpt-4o-mini", ' ...
                        'messages=[' ...
                            '{"role": "system", "content": ', arg_sys,'}, ' ...
                            '{"role": "user", "content": ', arg_user,'} ' ...
                        '])']) )

                    LLM_result = pyrun('result=completion.choices[0].message.content','result');
                    LLM_result = string(LLM_result);
                    assert(size(LLM_result,1)==1)
                    assert(size(LLM_result,2)==1)
                    LLM_result=str2double(LLM_result);
                    assert(LLM_result>=0)
                    assert(LLM_result<=9)
                    
                    LLM_weight=0.1;
                    punct_cand_score_list(candidate_list(LLM_result)) = punct_cand_score_list(candidate_list(LLM_result)) + LLM_weight;
        
                    % 确定标点符号为新的起点
                    [~,o_new_punct]=max(punct_cand_score_list);
                else
                    o_new_punct = sum((punct_candidate>0).*(1:size(punct_candidate,1)).');
                end
                disp('Relocated')
                currentLine = punct_list(o_new_punct,3);

                x1=punct_list(o_new_punct,1); x2=rightBound+30; y1=lineBox(currentLine,1); y2=lineBox(currentLine,2); 
                eval(strcat('highLight',num2str(currentLine),'=fill([x1,x2,x2,x1],[y1,y1,y2,y2],''g'',''facealpha'',0.15);'))
                eval(strcat('set(highLight',num2str(currentLine),',{''LineStyle''},{''none''})')) %设置颜色和线宽

                currentLine=currentLine+1;
                lineProgress=leftBound;
                deviated=0;
                deviating=0;
                dev_z_cut=0;
                
                % beep; pause(.5); beep; pause % checkpoint

            end
            if ~deviated
                %% PDF Track 算法核
                if ~lineRead %(currentLine)
                    if gaze(1)>lineFinishBound
                        % lineRead(currentLine)=1;
                        lineRead=1;
                    end
                    if ~deviating
                        raw_gaze_Y_trace=[raw_gaze_Y_trace, raw_gaze(2)];
                    end
                else
                    if gaze(1)<lineStartBound
                        % lineRead(currentLine)=2;
                        lineRead=0;
    
                        % 一行读完时，若当前为正常阅读，则使用行的Y坐标修正Gaze bias
                        
                        if ~isempty(raw_gaze_Y_trace)
                            bias_data = [lineLoc(currentLine), mean(raw_gaze_Y_trace); bias_data];
                        end
                        N_bias_data=size(bias_data,1);
                        if N_bias_data
                            if N_bias_data==1
                                bias_b = bias_data(1,1)-bias_data(1,2);
                                bias_k = 1;
                            end
                            if N_bias_data>1
                                % bias_fade_rate=0.1; %最近的历史最重要
                                a=bias_data(:,1); b=bias_data(:,2);
                                bias_k=sum((b-mean(b)).*(a-mean(a)))/sum(power(b-mean(b),2));
                                bias_b=mean(a)-mean(bias_k*b);
                            end
                        end
                        
                        % 补齐行末高亮
                        x1=lineProgress; x2=rightBound+30; y1=lineBox(currentLine,1); y2=lineBox(currentLine,2); 
                        eval(strcat('highLight',num2str(currentLine),'=fill([x1,x2,x2,x1],[y1,y1,y2,y2],''g'',''facealpha'',0.15);'))
                        eval(strcat('set(highLight',num2str(currentLine),',{''LineStyle''},{''none''})')) %设置颜色和线宽
                        % lineProgress=wordBoxInCurrentLine(n,4);
                            
                        raw_gaze_Y_trace=[]; %一行读完，清空raw_gaze记录
                        currentLine=currentLine+1;
                        lineProgress=leftBound;
                    end
                    if currentLine>lineCount
                        break
                    end
                end
                %% 匹配该 line 中离 gaze 最近的 word
                wordBoxInCurrentLine=wordBoxInLine{currentLine};
                wordLocInCurrentLine=[(wordBoxInCurrentLine(:,3)+wordBoxInCurrentLine(:,4))/2,(wordBoxInCurrentLine(:,1)+wordBoxInCurrentLine(:,2))/2];
                [~,n]=min(abs(wordLocInCurrentLine(:,1)-gaze(1)));
                currentWord=wordBoxInCurrentLine(n,5);
                currentTxtId=wordBoxInCurrentLine(n,6);
                currentWordLoc=wordLocInCurrentLine(n,:);
                %% 根据行数highlight到最后已读的word
                if wordBoxInCurrentLine(n,4)-lineProgress>=lineWidth*0.05
                    x1=lineProgress; x2=wordBoxInCurrentLine(n,4); y1=lineBox(currentLine,1); y2=lineBox(currentLine,2); 
        %             delete(strcat('highLight',num2str(currentLine)))
                    eval(strcat('highLight',num2str(currentLine),'=fill([x1,x2,x2,x1],[y1,y1,y2,y2],''g'',''facealpha'',0.15);'))
                    eval(strcat('set(highLight',num2str(currentLine),',{''LineStyle''},{''none''})')) %设置颜色和线宽
                    lineProgress=wordBoxInCurrentLine(n,4);
                end
            end
        else
            if print_or_not 
                disp('Gaze not detected')
            end
        end
    end
%     PDF_data(o0,:)=[gaze,cursorLoc,currentWordLoc];
    pause(pTime)
end


my_eyetracker.stop_gaze_data()


% save('PDF_Mk2_Data_202305060706','PDF_data')
% TobiiError=mean(power(power(PDF_data(:,1)-PDF_data(:,3),2)+power(PDF_data(:,2)-PDF_data(:,4),2),.5))
% PDFError=mean(power(power(PDF_data(:,5)-PDF_data(:,3),2)+power(PDF_data(:,6)-PDF_data(:,4),2),.5))