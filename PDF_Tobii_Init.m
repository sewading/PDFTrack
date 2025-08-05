addpath(genpath('D:\MATLAB\Tobii'))
tobii = EyeTrackingOperations();
found_eyetrackers = tobii.find_all_eyetrackers()
my_eyetracker = found_eyetrackers(1)
pause(1)