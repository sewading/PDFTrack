%% PDF rendering
db={
    'a', 'b', 'c', 'd', 'e', 'f', 'g', 'h',...
    'i', 'j', 'k', 'l', 'm', 'n', 'o',...
    'p', 'q', 'r', 's', 't', 'u',...
    'v', 'w', 'x', 'y', 'z', ...
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H',...
     'I', 'J', 'K', 'L', 'M', 'N', 'O',...
     'P', 'Q', 'R', 'S', 'T', 'U',...
     'V', 'W', 'X', 'Y', 'Z', ...
     '0', '1', '2', '3', '4', '5', '6', '7', '8', '9' ...
    ' ', ',', '.', '?', '!', '''';
    41	41	39	41	40	25	41	43 ...
    	19	21	39	22	61	43	44 ...
    	44	44	29	39	26	41 ...
    	40	60	38	38	36 ...
    51	48	49	51	47	42	55	52 ...
    	23	37	48	39	64	51	56 ...
    	49	59	51	47	47	51 ...
    	50	74	49	49	48 ...
        40    40    40    40    40    40    40    40    40    40 ...
    36    30    30    40    30    20
};
N_db=length(db);
% txt='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklm4nopqrstuvwxyz  In this PAPER, we explore how to achieve reliable gaze tracking on mobile device.         +           Artificial intelligence research is a source of great technological advancement as well as ethical concern, as applied AI invades diverse aspects of human life. Yet true artificial general intelligence remains out the risks to global stability and humanity. aaaaaaaabbbbbbbbcccccccdddddddeeeeeeefffffffgggggggghhhhhhiiiiiiiiiijjjjjjjjjjkkkkkkkkkllllllllllllmmmmmmmnnnnnnnnooooopppppppqqqqqqqqqrrrrrrrrssssssstttttttuuuuuuuuvvvvvvwwwwwwxxxxxxxyyyyyyyzzzzzzzzz      AAAAABBBBBCCCCCCDDDDDDEEEEEEFFFFFFGGGGGHHHHHHIIIIIIIIIJJJJJJJJJKKKKKKKKKLLLLLLLLLMMMMMMMMNNNNNNNNNOOOOOOOPPPPPPPPQQQQQQRRRRRSSSSSSSSTTTTTTUUUUUUUUUVVVVVVWWWWWWWXXXXYYYYYYZZZZZZZ';
txt='Eye tracking is a sensor technology that can detect a person''s presence and follow what they are looking at in real time. The technology converts eye movements into a data stream that contains information such as pupil position, the gaze vector for each eye, and gaze point. In the 1800s, studies of eye movement were made using direct observations. For example, Louis mile Javal observed in 1879 that reading does not involve a smooth sweeping of the eyes along the text, as previously assumed, but a series of short stops called fixations and quick saccades. This observation raised important questions about reading, questions which were explored during the 1900s On which words do the eyes stop? For how long? When do they regress to already seen words? An example of fixations and saccades over text. This is the typical pattern of eye movement during reading. The eyes never move smoothly over still text. Edmund Huey built an early eye tracker, using a sort of contact lens with a hole for the pupil. The lens was connected to an aluminum pointer that moved in response to the movement of the eye. Huey studied and quantified regressions only a small proportion of saccades are regressions, and he showed that some words in a sentence are not fixated. The first non intrusive eye trackers were built by Guy Thomas Buswell in Chicago, using beams of light that were reflected on the eye, then recording on film. Buswell made systematic studies into reading and picture viewing.';
sizeControl=0.35;
lineHeight=60*sizeControl;
lineInterval=0;
word_interval=36;  db{2,63}=word_interval;
for o1=1:N_db
    db{2,o1}=db{2,o1}*sizeControl;
end
N=length(txt);
close all
render=figure;
xlim([250 1737])
ylim([154 917])
render.WindowState = 'maximized';
hold on
leftBound=280; 
rightBound=1680;
lineWidth=rightBound-leftBound;
x=leftBound;
y=880; 
lineCount=1;
lineLoc=y;
lineBox=[y-lineHeight/2, y+lineHeight/2]; % y1 y2
spaceCount=count(txt,' ');
txtBox=zeros(N,4);
letterCount=0;
letterLoc=zeros(N-spaceCount,4);  % y1 y2 x1 x2
wordCount=0;
wordBox=zeros(spaceCount,4);  % y1 y2 x1 x2
wordBoxInCurrentLine=[];
wordBoxInLine={};
wordCountInLine=0;
isLetter=0;
for o1=1:N
    width=40;
    isSpace=0;
    idb=63;
    y1=y-lineHeight/2;
    y2=y+lineHeight/2;
    for o2=1:N_db
        if txt(o1)==db{1,o2}
            width=db{2,o2};
            idb=o2;
            break
        end
    end
    txtBox(o1,:)=[y1,y2,x,x+width];
    wasLetter=isLetter;
    isLetter=idb<=62;
    letterCount=letterCount+isLetter;
    if isLetter
        letterLoc(letterCount,:)=[y1,y2,x,x+width];
        if ~wasLetter
            wordCount=wordCount+1;
            wordBox(wordCount,1:3)=[y1,y2,x];
            wordCountInLine=wordCountInLine+1;
            wordBoxInCurrentLine(wordCountInLine,:)=[y1,y2,x,0,wordCount];
%             wordBoxInLine{lineCount}=[wordBoxInLine{lineCount}; y1,y2,x,0];
        end
    else
        if wasLetter && ~isLetter
            wordBox(wordCount,4)=x;
            wordBoxInCurrentLine(wordCountInLine,4)=x;
%             wordBoxInLine{lineCount,wordCountInLine}=[wordBoxInLine{lineCount,wordCountInLine},x];
        end
        isSpace= idb==63;
        if isSpace && x==leftBound
                width=0;
                txtBox(o1,:)=[0,0,0,0];
        end
    end
    %% 打印
    text(x ,y ,txt(o1) , FontSize=44*sizeControl)
    %% 光标右移
    x=x+width;
    %% 换行
    if x>rightBound
        if isLetter
            wordBox(wordCount,4)=x;
            isLetter=0;
            wordBoxInCurrentLine(wordCountInLine,4)=x;
        end
        if ~isSpace
            text(x ,y ,'-' , FontSize=44*sizeControl)
        end
        x=leftBound;
        y=y-lineHeight-lineInterval;
%         if isLetter
%             wordCount=wordCount+1;
%             wordBox(wordCount,1:3)=[y1,y2,x];
% %             wordCountInLine=wordCountInLine+1;
% %             wordBoxInCurrentLine(wordCountInLine,:)=[y1,y2,x,0];
%         end
        wordBoxInLine{lineCount}=wordBoxInCurrentLine;
        wordBoxInCurrentLine=[];
        lineCount=lineCount+1;
        lineBox(lineCount,:)=[y-lineHeight/2, y+lineHeight/2];
        lineLoc(lineCount,1)=y;
        wordCountInLine=0;
    end
    fprintf('Letter: [ %c ]  Location: ( %6.2f , %6.2f )\n',txt(o1), x, 1080-y)
end
wordBoxInLine{lineCount}=wordBoxInCurrentLine;
assert(lineCount==size(lineLoc,1))
%% 用 scatter 在每个 word 上画圈，验证 word 统计结果
% temp=[mean(wordBox(:,3:4),2),mean(wordBox(:,1:2),2)];
% scatter(temp(:,1),temp(:,2));
%%

% for o1=1:N
%     x=o1*0.05-0.05;
%     y=0.2;
%     text(x ,y ,txt(o1) , FontSize=15)
%     fprintf('Letter: %c  Location: (%d,%d)\n',txt(o1), x, y)
% end

% scatter([300,400,500,600],[300,400,500,600],1, "filled")

% xticks(0:0.05:1)

% set(gcf,'Position',get(0,'ScreenSize'))
% set(gcf,'position',[-100 , -150 , 3200 , 1500])