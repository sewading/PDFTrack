g%% PDF_Tracker 无脑版本，直接把Tobii的结果对应到最近的word上并highlight
PDF_Renderer
PDF_Tobii_Init
pTime=   10    /1000;
% wordCount;
wordLoc=[(wordBox(:,3)+wordBox(:,4))/2,(wordBox(:,1)+wordBox(:,2))/2];
wordRead=zeros(wordCount,1);
clear PDF_data
%% 主循环
o0=0;
while 1
    o0=o0+1;
    %% 光标位置
    cursorLoc= (get(0, 'PointerLocation')-[1,1])*1.25;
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
        if validNum
            %% Tobii结果可用
            gaze=(leftGaze+rightGaze)/validNum;
            gaze=[0,1080]+gaze.*[1920,-1080];
%             fprintf('Gaze location: [ %6.2f , %6.2f ]\n',gaze(1),gaze(2))
            %% PDF Track 算法核
            %% 匹配最近 word
            [m,n]=min(sum(power(wordLoc-gaze,2),2));
            currentWordLoc=wordLoc(n,1:2);
            fprintf('Gaze location: [ %6.2f , %6.2f ], word location: [ %6.2f , %6.2f ], distance: %6.2f \n',gaze(1),gaze(2),wordLoc(n,1),wordLoc(n,2),m^.5)
            %% 若是第一次浏览该word，则highlight之
            if ~wordRead(n)
                x1=wordBox(n,3); x2=wordBox(n,4); y1=wordBox(n,1); y2=wordBox(n,2); 
                eval(strcat('highLight',num2str(n),'=fill([x1,x2,x2,x1],[y1,y1,y2,y2],''y'',''facealpha'',0.33);'))
%                 fill([x1,x2,x2,x1],[y1,y1,y2,y2],'y','facealpha',0.33);
                eval(strcat('set(highLight',num2str(n),',{''LineStyle''},{''none''})')) %设置颜色和线宽
            end
            wordRead(n)=1;
        else
            disp('Gaze not detected')
        end
    end
%     PDF_data(o0,:)=[gaze,cursorLoc,currentWordLoc];
    pause(pTime)
end
save('PDF_Mk0_Data_20230506','PDF_data')
TobiiError=mean(power(power(PDF_data(:,1)-PDF_data(:,3),2)+power(PDF_data(:,2)-PDF_data(:,4),2),.5))
PDFError=mean(power(power(PDF_data(:,5)-PDF_data(:,3),2)+power(PDF_data(:,6)-PDF_data(:,4),2),.5))