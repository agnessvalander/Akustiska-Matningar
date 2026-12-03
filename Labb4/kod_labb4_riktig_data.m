
% %% LAB 4 - Structure-borne sound transmission loss
% % Test of loading real measurement data
% % No joint - Accelerometer - Left excitation
% 
% clear;
% close all;
% clc;
% 
% %% 1. Material and measurement parameters
% 
% rho = 1020;          
% h = 0.002;           
% epsilon = 0.01;      
% E = 3.5e10*(1 + 1i*epsilon);
% 
% D = E*h^3/12;
% s = 0.025;
% 
% %% 2. Select folder
% 
% % The current MATLAB folder should be Labb4
% 
% data_folder = fullfile(pwd, 'No joint', 'Lazer NJ');
% fprintf('Reading files from:\n%s\n', data_folder);
% 
% %% 3. Select frequency ranges
% 
% frequency_ranges = {
%     '100_2300hz'
%     '2300_5000hz'
% };
% 
% %% 4. Load measurements
% 
% % Excitation 1 = right side (beam A): R_ prefix
% % Excitation 2 = left side (beam B): no prefix
% 
% for band = 1:length(frequency_ranges)
% 
%     range = frequency_ranges{band};
% 
%     for excitation = 1:2
% 
%         for p = 1:4
% 
%             if excitation == 1
%              % Right excitation
%                 filename = sprintf('NJR_laser_p%d_%s.dat', p, range);
%             else
%                 % Left excitation
%                 filename = sprintf('NJ_laser_p%d_%s.dat', p, range);
%             end
% 
%             filepath = fullfile(data_folder, filename);
% 
%             if ~isfile(filepath)
%                 error('File not found: %s', filepath);
%             end
% 
%             [~, spectra] = readMWLdaq_LV(filepath, 'spectra');
% 
%             all_spectra{band,excitation,p} = spectra;
% 
%             fprintf('Loaded: %s\n', filename);
% 
%         end
%     end
% end
% 
% disp('All files loaded successfully!');
% 
% 
% %% 5. Construct complex transfer functions
% 
% for band = 1:length(frequency_ranges)
% 
%     for excitation = 1:2
% 
%         for p = 1:4
% 
%             spectra = all_spectra{band,excitation,p};
% 
%             % Extract frequency, amplitude and phase
%             f = spectra.sig_1_AMP0(:,1);
%             AMP = spectra.sig_1_AMP0(:,2);
%             Phi = spectra.sig_2_Phi0(:,2);
% 
%             % Save frequency vector
%             freq{band,excitation,p} = f;
% 
%             % Construct complex transfer function
%             H{band,excitation,p} = AMP .* exp(1i*Phi*pi/180);
% 
%         end
%     end
% end
% 
% disp('Complex transfer functions constructed!');
% %% 6. Plot one transfer function as a test
% 
% figure;
% 
% for band = 1:2
% 
%     % Plot point 1, right excitation (beam A)
%     f_plot = freq{band,1,1};
%     H_plot = H{band,1,1};
% 
%     % Select frequency range
%     if band == 1
%         valid = f_plot >= 100 & f_plot <= 2300;
%         band_title = '100-2300 Hz';
%     else
%         valid = f_plot >= 2300 & f_plot <= 5000;
%         band_title = '2300-5000 Hz';
%     end
% 
%     f_plot = f_plot(valid);
%     H_plot = H_plot(valid);
% 
%     subplot(2,2,2*band-1);
%     semilogx(f_plot,abs(H_plot));
%     grid on;
%     xlabel('Frequency [Hz]');
%     ylabel('|H|');
%     title(['Magnitude - Point 1, ',band_title]);
% 
%     subplot(2,2,2*band);
%     semilogx(f_plot,angle(H_plot)*180/pi);
%     grid on;
%     xlabel('Frequency [Hz]');
%     ylabel('Phase [degrees]');
%     title(['Phase - Point 1, ',band_title]);
% 
% end
% 
% 
% %% 7. Check frequency resolution
% 
% for band = 1:2
% 
%     f = freq{band,1,1};
% 
%     fprintf('\nFrequency band %d:\n',band);
%     fprintf('First frequencies: ');
%     disp(f(1:10).');
% 
%     fprintf('Frequency resolution: %.2f Hz\n',mean(diff(f)));
% 
% end
% 
% 
% %% 8. Wave decomposition
% 
% %% 8. Wave decomposition for both excitations
% 
% for band = 1:length(frequency_ranges)
% 
%     % Frequency vector
%     f = freq{band,1,1};
% 
%     % Check that all measurements have matching frequency vectors
%     for excitation = 1:2
%         for p = 1:4
% 
%             if ~isequal(f, freq{band,excitation,p})
%                 error('Frequency vectors do not match!');
%             end
% 
%         end
%     end
% 
%     % Calculate bending wave number
%     k = sqrt(2*pi*f).*(rho*h/D).^(1/4);
% 
%     % Exponential terms
%     pjk = exp(1i*k*s);
%     mjk = exp(-1i*k*s);
%     jks = 2i*sin(k*s);
% 
%     % Calculate waves for both excitation cases
%     for excitation = 1:2
% 
%         H1 = H{band,excitation,1};
%         H2 = H{band,excitation,2};
%         H3 = H{band,excitation,3};
%         H4 = H{band,excitation,4};
% 
%         % Beam A: points 1 and 2 (right side)
%         Am{band,excitation} = ...
%             mjk.*(H1.*pjk-H2)./jks;
% 
%         Ap{band,excitation} = ...
%             pjk.*(H2-H1.*mjk)./jks;
% 
%         % Beam B: points 3 and 4 (left side)
%         Bm{band,excitation} = ...
%             mjk.*(H4.*pjk-H3)./jks;
% 
%         Bp{band,excitation} = ...
%             pjk.*(H3-H4.*mjk)./jks;
% 
%     end
% end
% 
% disp('Wave decomposition completed for both excitations!');
% 
% %% 9. Calculate scattering coefficients using equation 10.24
% 
% for band = 1:length(frequency_ranges)
% 
%     f = freq{band,1,1};
%     N = length(f);
% 
%     % Preallocate coefficient vectors
%     ra{band}  = nan(N,1);
%     rb{band}  = nan(N,1);
%     tab{band} = nan(N,1);
%     tba{band} = nan(N,1);
% 
%     % Calculate coefficients at each frequency
%     for n = 1:N
% 
%         % Matrix X: incoming waves
%         X = [Am{band,1}(n), Am{band,2}(n);
%              Bm{band,1}(n), Bm{band,2}(n)];
% 
%         % Matrix Y: outgoing waves
%         Y = [Ap{band,1}(n), Ap{band,2}(n);
%              Bp{band,1}(n), Bp{band,2}(n)];
% 
%         % Avoid frequencies where X is singular or ill-conditioned
%         if rcond(X) > 1e-10
% 
%             % Scattering matrix: S = Y/X
%             S = Y / X;
% 
%             % Extract coefficients
%             ra{band}(n)  = S(1,1);
%             tba{band}(n) = S(1,2);
%             tab{band}(n) = S(2,1);
%             rb{band}(n)  = S(2,2);
% 
%         end
%     end
% 
% end
% 
% disp('Scattering coefficients calculated!');
% 
% %% Check conditioning of incoming-wave matrix
% 
% for band = 1:2
% 
%     f = freq{band,1,1};
%     N = length(f);
% 
%     % Calculate reciprocal condition number for every frequency
%     condition = nan(N,1);
% 
%     for n = 1:N
% 
%         X = [Am{band,1}(n), Am{band,2}(n);
%              Bm{band,1}(n), Bm{band,2}(n)];
% 
%         condition(n) = rcond(X);
% 
%     end
% 
%     % Select frequency range
%     if band == 1
%         valid = f >= 100 & f <= 2300;
%         band_title = '100-2300 Hz';
%     else
%         valid = f >= 2300 & f <= 5000;
%         band_title = '2300-5000 Hz';
%     end
% 
%     % Extract values within the frequency range
%     values = condition(valid);
% 
%     % Plot conditioning
%     figure;
%     semilogx(f(valid),values);
%     grid on;
% 
%     xlabel('Frequency [Hz]');
%     ylabel('rcond(X)');
%     title(['Conditioning of incoming-wave matrix - ',band_title]);
% 
%     % Print statistics
%     fprintf('\n%s\n',band_title);
% 
%     fprintf('Median rcond: %.6f\n',median(values));
%     fprintf('Minimum rcond: %.6f\n',min(values));
% 
%     fprintf('Fraction below 0.01: %.1f %%\n', ...
%         100*sum(values < 0.01)/length(values));
% 
%     fprintf('Fraction below 0.001: %.1f %%\n', ...
%         100*sum(values < 0.001)/length(values));
% 
%     fprintf('Fraction below 0.0001: %.1f %%\n', ...
%         100*sum(values < 0.0001)/length(values));
% 
% end
% 
% %% 10. Calculate transmission loss and check reciprocity
% 
% for band = 1:length(frequency_ranges)
% 
%     % Transmission loss
%     TL{band} = -10*log10(abs(tab{band}).^2);
% 
%     % Difference between transmission coefficients
%     reciprocity_error{band} = abs(tab{band} - tba{band});
% 
% end
% 
% disp('Transmission loss calculated!');
% 
% %% 11. Check reciprocity
% 
% for band = 1:2
% 
%     f = freq{band,1,1};
% 
%     if band == 1
%         valid = f >= 100 & f <= 2300;
%     else
%         valid = f >= 2300 & f <= 5000;
%     end
% 
%     valid = valid & isfinite(tab{band}) & isfinite(tba{band});
% 
%     % Relative difference between transmission coefficients
%     relative_error = abs(tab{band}(valid)-tba{band}(valid)) ...
%         ./ max(abs(tab{band}(valid)),abs(tba{band}(valid)));
% 
%     fprintf('\nBand %d:\n',band);
%     fprintf('Mean relative reciprocity error: %.4f\n',mean(relative_error));
%     fprintf('Maximum relative reciprocity error: %.4f\n',max(relative_error));
% 
% end
% 
% 
% %% 12. Plot transmission loss
% 
% for band = 1:2
% 
%     f = freq{band,1,1};
% 
%     if band == 1
%         valid = f >= 100 & f <= 2300;
%         band_title = '100-2300 Hz';
%     else
%         valid = f >= 2300 & f <= 5000;
%         band_title = '2300-5000 Hz';
%     end
% 
%     valid = valid & isfinite(TL{band});
% 
%     figure;
% 
%     semilogx(f(valid),TL{band}(valid),'LineWidth',1);
%     grid on;
% 
%     xlabel('Frequency [Hz]');
%     ylabel('Transmission loss [dB]');
%     title(['Transmission loss - ',band_title]);
% 
% end




%% LAB 4 - Structure-borne sound transmission loss
% Analysis of all 48 measurement files
%
% Data sets:
% 1. No joint - Accelerometer
% 2. No joint - Laser
% 3. Joint - Laser
%
% Excitation 1 = right side (beam A)
% Excitation 2 = left side (beam B)

clear;
close all;
clc;

%% 1. Material and measurement parameters

rho = 1020;
h = 0.002;
epsilon = 0.01;
E = 3.5e10*(1 + 1i*epsilon);

D = E*h^3/12;
s = 0.025;

frequency_ranges = {
    '100_2300hz'
    '2300_5000hz'
};

%% 2. Define the three data sets

datasets(1).name = 'No joint - Accelerometer';
datasets(1).folder = fullfile(pwd,'No joint','Accelerometer NJ');
datasets(1).rightPattern = 'R_p%d_%s.dat';
datasets(1).leftPattern = 'p%d_%s.dat';

datasets(2).name = 'No joint - Laser';
datasets(2).folder = fullfile(pwd,'No joint','Lazer NJ');
datasets(2).rightPattern = 'NJR_laser_p%d_%s.dat';
datasets(2).leftPattern = 'NJ_laser_p%d_%s.dat';

datasets(3).name = 'Joint - Laser';
datasets(3).folder = fullfile(pwd,'Joint');
datasets(3).rightPattern = 'JRp%d_%s.dat';
datasets(3).leftPattern = 'Jp%d_%s.dat';

nDatasets = length(datasets);
nBands = length(frequency_ranges);

%% 3. Load all measurement files

for d = 1:nDatasets

    fprintf('\n========================================\n');
    fprintf('Loading: %s\n',datasets(d).name);
    fprintf('========================================\n');

    for band = 1:nBands

        range = frequency_ranges{band};

        for excitation = 1:2

            for p = 1:4

                if excitation == 1
                    filename = sprintf( ...
                        datasets(d).rightPattern,p,range);
                else
                    filename = sprintf( ...
                        datasets(d).leftPattern,p,range);
                end

                filepath = fullfile(datasets(d).folder,filename);

                if ~isfile(filepath)
                    error('File not found: %s',filepath);
                end

                [~,spectra] = readMWLdaq_LV(filepath,'spectra');

                % Extract frequency, magnitude and phase
                f_amp = spectra.sig_1_AMP0(:,1);
                f_phi = spectra.sig_2_Phi0(:,1);

                if ~isequal(f_amp,f_phi)
                    error('Amplitude and phase frequency vectors differ: %s',filename);
                end

                AMP = spectra.sig_1_AMP0(:,2);
                Phi = spectra.sig_2_Phi0(:,2);

                % Construct complex transfer function
                H{d,band,excitation,p} = ...
                    AMP .* exp(1i*Phi*pi/180);

                % Store frequency vector
                if excitation == 1 && p == 1
                    freq{d,band} = f_amp;
                elseif ~isequal(freq{d,band},f_amp)
                    error('Frequency vectors do not match in %s',filename);
                end

                fprintf('Loaded: %s\n',filename);

            end
        end
    end
end

disp('All 48 measurement files loaded successfully!');


%% 4. Plot example transfer functions

for d = 1:nDatasets

    figure('Name',['Transfer functions - ',datasets(d).name]);

    for band = 1:nBands

        f = freq{d,band};

        if band == 1
            valid = f >= 100 & f <= 2300;
            bandTitle = '100-2300 Hz';
        else
            valid = f >= 2300 & f <= 5000;
            bandTitle = '2300-5000 Hz';
        end

        Hplot = H{d,band,1,1};

        subplot(2,2,2*band-1);
        semilogx(f(valid),abs(Hplot(valid)));
        grid on;
        xlabel('Frequency [Hz]');
        ylabel('|H|');
        title(['Magnitude - ',bandTitle]);

        subplot(2,2,2*band);
        semilogx(f(valid),angle(Hplot(valid))*180/pi);
        grid on;
        xlabel('Frequency [Hz]');
        ylabel('Phase [degrees]');
        title(['Phase - ',bandTitle]);

    end

    sgtitle(['Transfer function - ',datasets(d).name]);

end


%% 5. Wave decomposition

for d = 1:nDatasets

    for band = 1:nBands

        f = freq{d,band};

        % Bending wave number
        k = sqrt(2*pi*f).*(rho*h/D).^(1/4);

        % Terms used in wave decomposition
        pjk = exp(1i*k*s);
        mjk = exp(-1i*k*s);
        sin_ks = sin(k*s);
        jks = 2i*sin_ks;

        % Store diagnostic quantity
        sinKS{d,band} = abs(sin_ks);

        % Avoid numerical division close to sin(k*s) = 0
        waveValid = abs(sin_ks) > 1e-6;

        for excitation = 1:2

            H1 = H{d,band,excitation,1};
            H2 = H{d,band,excitation,2};
            H3 = H{d,band,excitation,3};
            H4 = H{d,band,excitation,4};

            % Beam A: points 1 and 2
            Am{d,band,excitation} = ...
                mjk.*(H1.*pjk-H2)./jks;

            Ap{d,band,excitation} = ...
                pjk.*(H2-H1.*mjk)./jks;

            % Beam B: points 3 and 4
            Bm{d,band,excitation} = ...
                mjk.*(H4.*pjk-H3)./jks;

            Bp{d,band,excitation} = ...
                pjk.*(H3-H4.*mjk)./jks;

            % Mark frequencies close to decomposition singularities
            Am{d,band,excitation}(~waveValid) = NaN;
            Ap{d,band,excitation}(~waveValid) = NaN;
            Bm{d,band,excitation}(~waveValid) = NaN;
            Bp{d,band,excitation}(~waveValid) = NaN;

        end
    end
end

disp('Wave decomposition completed!');


%% 6. Calculate scattering coefficients (equation 10.24)

for d = 1:nDatasets

    for band = 1:nBands

        f = freq{d,band};
        N = length(f);

        ra{d,band} = nan(N,1);
        rb{d,band} = nan(N,1);
        tab{d,band} = nan(N,1);
        tba{d,band} = nan(N,1);

        rcondX{d,band} = nan(N,1);

        for n = 1:N

            % Incoming waves
            X = [Am{d,band,1}(n), Am{d,band,2}(n);
                 Bm{d,band,1}(n), Bm{d,band,2}(n)];

            % Outgoing waves
            Y = [Ap{d,band,1}(n), Ap{d,band,2}(n);
                 Bp{d,band,1}(n), Bp{d,band,2}(n)];

            % Check conditioning
            if all(isfinite(X(:))) && all(isfinite(Y(:)))

                rcondX{d,band}(n) = rcond(X);

                if rcondX{d,band}(n) > 1e-10

                    % Scattering matrix
                    S = Y/X;

                    ra{d,band}(n) = S(1,1);
                    tba{d,band}(n) = S(1,2);
                    tab{d,band}(n) = S(2,1);
                    rb{d,band}(n) = S(2,2);

                end
            end
        end
    end
end

disp('Scattering coefficients calculated!');


%% 7. Calculate transmission loss and reciprocity

for d = 1:nDatasets

    for band = 1:nBands

        % Transmission loss
        TL{d,band} = -10*log10(abs(tab{d,band}).^2);

        % Absolute reciprocity difference
        reciprocityError{d,band} = ...
            abs(tab{d,band}-tba{d,band});

        % Relative reciprocity difference
        reciprocityRelative{d,band} = ...
            reciprocityError{d,band} ./ ...
            max(abs(tab{d,band}),abs(tba{d,band}));

    end
end

disp('Transmission loss and reciprocity calculated!');


%% 8. Plot transmission loss

for d = 1:nDatasets

    figure('Name',['Transmission loss - ',datasets(d).name]);

    for band = 1:nBands

        f = freq{d,band};

        if band == 1
            valid = f >= 100 & f <= 2300;
            bandTitle = '100-2300 Hz';
        else
            valid = f >= 2300 & f <= 5000;
            bandTitle = '2300-5000 Hz';
        end

        valid = valid & isfinite(TL{d,band});

        subplot(2,1,band);
        semilogx(f(valid),TL{d,band}(valid),'LineWidth',1);
        grid on;
        xlabel('Frequency [Hz]');
        ylabel('Transmission loss [dB]');
        title(bandTitle);

    end

    sgtitle(['Transmission loss - ',datasets(d).name]);

end


%% 9. Plot conditioning of incoming-wave matrix

for d = 1:nDatasets

    figure('Name',['Conditioning - ',datasets(d).name]);

    for band = 1:nBands

        f = freq{d,band};

        if band == 1
            valid = f >= 100 & f <= 2300;
            bandTitle = '100-2300 Hz';
        else
            valid = f >= 2300 & f <= 5000;
            bandTitle = '2300-5000 Hz';
        end

        subplot(2,1,band);
        semilogx(f(valid),rcondX{d,band}(valid));
        grid on;
        xlabel('Frequency [Hz]');
        ylabel('rcond(X)');
        title(bandTitle);

        values = rcondX{d,band}(valid);
        values = values(isfinite(values));

        fprintf('\n%s - %s\n',datasets(d).name,bandTitle);
        fprintf('Median rcond: %.6g\n',median(values));
        fprintf('Minimum rcond: %.6g\n',min(values));
        fprintf('Fraction below 0.01: %.1f %%\n', ...
            100*sum(values < 0.01)/length(values));
        fprintf('Fraction below 0.001: %.1f %%\n', ...
            100*sum(values < 0.001)/length(values));

    end

    sgtitle(['Conditioning - ',datasets(d).name]);

end


%% 10. Plot wave decomposition sensitivity

for d = 1:nDatasets

    figure('Name',['Wave decomposition sensitivity - ',datasets(d).name]);

    for band = 1:nBands

        f = freq{d,band};

        if band == 1
            valid = f >= 100 & f <= 2300;
            bandTitle = '100-2300 Hz';
        else
            valid = f >= 2300 & f <= 5000;
            bandTitle = '2300-5000 Hz';
        end

        subplot(2,1,band);
        semilogx(f(valid),sinKS{d,band}(valid));
        grid on;
        xlabel('Frequency [Hz]');
        ylabel('|sin(ks)|');
        title(bandTitle);

    end

    sgtitle(['Wave decomposition sensitivity - ',datasets(d).name]);

end


%% 11. Plot reciprocity

for d = 1:nDatasets

    figure('Name',['Reciprocity - ',datasets(d).name]);

    for band = 1:nBands

        f = freq{d,band};

        if band == 1
            valid = f >= 100 & f <= 2300;
            bandTitle = '100-2300 Hz';
        else
            valid = f >= 2300 & f <= 5000;
            bandTitle = '2300-5000 Hz';
        end

        valid = valid & isfinite(reciprocityRelative{d,band});

        subplot(2,1,band);
        semilogx(f(valid),reciprocityRelative{d,band}(valid));
        grid on;
        xlabel('Frequency [Hz]');
        ylabel('Relative reciprocity error');
        title(bandTitle);

        values = reciprocityRelative{d,band}(valid);

        fprintf('\nReciprocity - %s - %s\n', ...
            datasets(d).name,bandTitle);
        fprintf('Mean relative error: %.4f\n',mean(values));
        fprintf('Median relative error: %.4f\n',median(values));
        fprintf('Maximum relative error: %.4f\n',max(values));

    end

    sgtitle(['Reciprocity - ',datasets(d).name]);

end


%% 12. Compare transmission loss between data sets

for band = 1:nBands

    figure('Name',['Transmission loss comparison - Band ',num2str(band)]);
    hold on;

    for d = 1:nDatasets

        f = freq{d,band};

        if band == 1
            valid = f >= 100 & f <= 2300;
        else
            valid = f >= 2300 & f <= 5000;
        end

        valid = valid & isfinite(TL{d,band});

        semilogx(f(valid),TL{d,band}(valid), ...
            'DisplayName',datasets(d).name);

    end

    grid on;
    xlabel('Frequency [Hz]');
    ylabel('Transmission loss [dB]');
    title(['Transmission loss comparison - Band ',num2str(band)]);
    legend('Location','best');
    hold off;

end


%% 13. Simplified symmetric-joint method

for dataset = 1:3

    for band = 1:length(frequency_ranges)

        f = freq{dataset,band,1};

        % Calculate coefficients separately for each excitation
        for excitation = 1:2

            % Incoming and outgoing waves
            Aminus = Am{dataset,band,excitation};
            Aplus  = Ap{dataset,band,excitation};
            Bminus = Bm{dataset,band,excitation};
            Bplus  = Bp{dataset,band,excitation};

            % Denominator in equation (10.26)
            denominator = Aminus.^2 - Bminus.^2;

            % Reflection and transmission coefficients
            r_sym{dataset,band,excitation} = ...
                (Aminus.*Aplus - Bminus.*Bplus) ./ denominator;

            t_sym{dataset,band,excitation} = ...
                (Aminus.*Bplus - Bminus.*Aplus) ./ denominator;

            % Transmission loss
            TL_sym{dataset,band,excitation} = ...
                -10*log10(abs(t_sym{dataset,band,excitation}).^2);

        end
    end
end

disp('Simplified symmetric method calculated for all datasets!');
%% 14. Compare the two methods

for dataset = 1:3

    for band = 1:2

        f = freq{dataset,band,1};

        if band == 1
            valid = f >= 100 & f <= 2300;
            band_title = '100-2300 Hz';
        else
            valid = f >= 2300 & f <= 5000;
            band_title = '2300-5000 Hz';
        end

        figure;

        semilogx(f(valid), TL{dataset,band}(valid), 'k', ...
            'LineWidth', 1.2);
        hold on;

        semilogx(f(valid), TL_sym{dataset,band,1}(valid), ...
            'b', 'LineWidth', 1);

        semilogx(f(valid), TL_sym{dataset,band,2}(valid), ...
            'r', 'LineWidth', 1);

        grid on;
        xlabel('Frequency [Hz]');
        ylabel('Transmission loss [dB]');

        title([datasets(dataset).name, ' - ', band_title]);

        legend('General method', ...
               'Symmetric method - right excitation', ...
               'Symmetric method - left excitation', ...
               'Location', 'best');

    end
end
%% 15. Save all results

save('results_Lab4_all_data.mat', ...
    'datasets','frequency_ranges','freq','H', ...
    'Am','Ap','Bm','Bp','sinKS', ...
    'ra','rb','tab','tba','rcondX', ...
    'TL','reciprocityError','reciprocityRelative');

disp('All results saved in results_Lab4_all_data.mat');

%% 16. Save all figures

outputFolder = fullfile(pwd, 'Saved figures');

if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end

figures = findall(0, 'Type', 'figure');

for i = 1:length(figures)

    fig = figures(i);

    filename = fullfile(outputFolder, ...
        sprintf('Figure_%02d.png', i));

    exportgraphics(fig, filename, 'Resolution', 300);

end

disp('All figures saved successfully!');