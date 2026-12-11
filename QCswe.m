% Quality control function for CRNS SWE daily series
% Coded by Mario Gallarate on 10/09/2026
%
% This QC has been developed for the CRITSWE dataset
%
% A detailed description of the QC and its thresholds is given on the CRITSWE data paper by Gallarate et al. submitted to Geoscience Data Journal (DOI pending)
% 
%
% TO OBTAIN A QUALITY CONTROLLED SERIES RUN THE LINE
%
% output_timetable = QCswe(input_timetable,min_SWE,max_SWE,min_rho,max_rho,max_freshrho,err_type);
%
%
% NAMING CONVENTION FOR INPUT TIMETABLE VARIABLES (DAILY AGGREGATED):
%
% HS_AWS: snow depth from automated station
% Nr: normalised neutron counts
% SWE: snow water equivalent from CRNS probe
% StDev: standard deviation of SWE
% MaxErr: maximum error of SWE
% 
% THRESHOLD VALUES ADOPTED FOR CRITSWE:
%
% min_SWE = 0
% max_SWE = 3000
% min_rho = 50
% max_rho = 800
% max_freshrho = 250
% err_type = "StDev"




function QCseries = QCswe(TT,min_SWE,max_SWE,min_rho,max_rho,max_freshrho,err_type)


QCseries=TT;  %copy timetable
QCseries.Properties.DimensionNames{1}='Day';
QCseries.SWE=round(QCseries.SWE);%round to the nearest integer SWE, its error and st. dev., and HS
QCseries.StDev=round(QCseries.StDev);
QCseries.MaxErr=round(QCseries.MaxErr);
QCseries.HS_AWS=round(QCseries.HS_AWS); 

QCseries.rho=nan(height(QCseries),1); %density var
QCseries.rhomin=nan(height(QCseries),1);
QCseries.rhomax=nan(height(QCseries),1);
QCseries.deltaw=nan(height(QCseries),1); %swe difference var
QCseries.hsdelta=nan(height(QCseries),1); %HS difference var
QCseries.delrho=nan(height(QCseries),1); %swe difference density var


QCseries.flag=zeros(height(QCseries),1); %create flag var (0-->good)
QCseries.flag(isnan(QCseries.SWE))=nan; % if missing SWE then missing flag --> no data
%QCseries.flag(isnan(QCseries.Nr))=nan; % if missing Nr then missing flag --> no data

%Level 1: unrealistic data constrained by min_SWE and max_SWE (flag=1)
QCseries.flag((QCseries.SWE<min_SWE | QCseries.SWE>max_SWE) & QCseries.flag==0)=1;

%Level 2: no snow height data (flag=2)
QCseries.flag((isnan(QCseries.HS_AWS) | QCseries.HS_AWS <= 0) & QCseries.flag==0)=2;

%Level 3: snow density check constrained by min_rho and max_rho (flag=3)
good=find(QCseries.flag==0);

switch err_type

    case "StDev" %range of SWE determined by standard deviation
       QCseries.rhomin(good)=(QCseries.SWE(good)-QCseries.StDev(good))./(QCseries.HS_AWS(good)/100);
       QCseries.rhomax(good)=(QCseries.SWE(good)+QCseries.StDev(good))./(QCseries.HS_AWS(good)/100);
       QCseries.flag(QCseries.rhomin<min_rho | QCseries.rhomax>max_rho)=3;

    case "MaxErr" %range of SWE determined by maximum error
       QCseries.rhomin(good)=(QCseries.SWE(good)-QCseries.MaxErr(good))./(QCseries.HS_AWS(good)/100);
       QCseries.rhomax(good)=(QCseries.SWE(good)+QCseries.MaxErr(good))./(QCseries.HS_AWS(good)/100);
       QCseries.flag(QCseries.rhomin<min_rho | QCseries.rhomax>max_rho)=3;

    otherwise
        QCseries.rho(good)=QCseries.SWE(good)./(QCseries.HS_AWS(good)/100); %compute density
        QCseries.flag(QCseries.rho<min_rho | QCseries.rho>max_rho)=3;

end



%Level 4: incongruent variations (flag=4)

switch err_type

    case "StDev"
        swemax=QCseries.SWE+QCseries.StDev;
        swemin=QCseries.SWE-QCseries.StDev;

    case "MaxErr"
        swemax=QCseries.SWE+QCseries.MaxErr;
        swemin=QCseries.SWE-QCseries.MaxErr;

    otherwise
        swemax=QCseries.SWE;
        swemin=QCseries.SWE;
end

good=find(QCseries.flag==0);

for i=2:height(good)

    if good(i)-good(i-1)<5
        
        j=good(i);
        k=good(i-1);
        QCseries.deltaw(j)=swemin(j)-swemax(k);
        QCseries.hsdelta(j)=QCseries.HS_AWS(j)-QCseries.HS_AWS(k);

    end

end
QCseries.flag(QCseries.deltaw < 0 & QCseries.hsdelta >=5)=4;
QCseries.flag(QCseries.deltaw > 0 & QCseries.hsdelta <=-5)=4;

%Level 5: irrealistic fresh snow density (flag=5)

good=find(QCseries.flag==0 & QCseries.hsdelta>=5);

QCseries.delrho(good)=QCseries.deltaw(good)./(QCseries.hsdelta(good)/100);
QCseries.flag(QCseries.delrho<min_rho | QCseries.delrho>max_freshrho)=5;

%Level 6: High internal variability of hourly SWE data (only with StDev or
%MaxErr) (flag=6, ovverrides all previous flags)

switch err_type

    case "StDev"

        QCseries.flag(QCseries.StDev > 10 & QCseries.StDev > abs(QCseries.SWE)*0.125)=6;

    case "MaxErr"

        QCseries.flag(QCseries.MaxErr > 10 & QCseries.MaxErr > abs(QCseries.SWE)*0.125)=6;

    otherwise
        QCseries.flag=QCseries.flag;
end

% Delete variables not needed in otuput
QCseries.rho=[];
QCseries.rhomin=[];
QCseries.rhomax=[];
QCseries.deltaw=[];
QCseries.hsdelta=[];
QCseries.delrho=[];

end