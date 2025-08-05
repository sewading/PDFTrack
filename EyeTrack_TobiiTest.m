%% 测试Tobii的误差
PDF_Tobii_Init
N=100000;
locTobii=zeros(N,2)-1;
locCursor=zeros(N,2)-1;
disp('3......')
pause(1)
disp('2......')
pause(1)
disp('1......')
pause(1)
for o1=1:N
    locCursor(o1,:)= (get(0, 'PointerLocation')-[1,1])*1.25;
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
            %% Tobii 结果可用
            gaze=(leftGaze+rightGaze)/validNum;
            gaze=[0,1080]+gaze.*[1920,-1080];
            fprintf('Gaze location: [ %6.2f , %6.2f ]\n',gaze(1),gaze(2))
            locTobii(o1,:)=gaze;
        else
            disp('Gaze not detected')
        end
    end
end
data=[locTobii,locCursor];
data(locTobii(:,1)==-1,:)=[];
error=norms(data(:,1:2)-data(:,3:4));
mean(error)