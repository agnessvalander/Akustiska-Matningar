
%% LAB 4 - Structure-borne sound transmission loss
% Test of loading real measurement data
% No joint - Accelerometer - Left excitation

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

%% 2. Select folder

% The current MATLAB folder should be Labb4

data_folder = fullfile(pwd, 'No joint', 'Accelerometer NJ');
fprintf('Reading files from:\n%s\n', data_folder);

%% 3. Select frequency ranges

frequency_ranges = {
    '100_2300hz'
    '2300_5000hz'
};

%% 4. Load measurements

% Excitation 1 = right side (beam A): R_ prefix
% Excitation 2 = left side (beam B): no prefix

for band = 1:length(frequency_ranges)

    range = frequency_ranges{band};

    for excitation = 1:2

        for p = 1:4

            if excitation == 1
                filename = sprintf('R_p%d_%s.dat', p, range);
            else
                filename = sprintf('p%d_%s.dat', p, range);
            end

            filepath = fullfile(data_folder, filename);

            if ~isfile(filepath)
                error('File not found: %s', filepath);
            end

            [~, spectra] = readMWLdaq_LV(filepath, 'spectra');

            all_spectra{band,excitation,p} = spectra;

            fprintf('Loaded: %s\n', filename);

        end
    end
end

disp('All files loaded successfully!');


%% 5. Construct complex transfer functions

for band = 1:length(frequency_ranges)

    for excitation = 1:2

        for p = 1:4

            spectra = all_spectra{band,excitation,p};

            % Extract frequency, amplitude and phase
            f = spectra.sig_1_AMP0(:,1);
            AMP = spectra.sig_1_AMP0(:,2);
            Phi = spectra.sig_2_Phi0(:,2);

            % Save frequency vector
            freq{band,excitation,p} = f;

            % Construct complex transfer function
            H{band,excitation,p} = AMP .* exp(1i*Phi*pi/180);

        end
    end
end

disp('Complex transfer functions constructed!');
%% 6. Plot one transfer function as a test

figure;

for band = 1:2

    % Plot point 1, right excitation (beam A)
    f_plot = freq{band,1,1};
    H_plot = H{band,1,1};

    % Select frequency range
    if band == 1
        valid = f_plot >= 100 & f_plot <= 2300;
        band_title = '100-2300 Hz';
    else
        valid = f_plot >= 2300 & f_plot <= 5000;
        band_title = '2300-5000 Hz';
    end

    f_plot = f_plot(valid);
    H_plot = H_plot(valid);

    subplot(2,2,2*band-1);
    semilogx(f_plot,abs(H_plot));
    grid on;
    xlabel('Frequency [Hz]');
    ylabel('|H|');
    title(['Magnitude - Point 1, ',band_title]);

    subplot(2,2,2*band);
    semilogx(f_plot,angle(H_plot)*180/pi);
    grid on;
    xlabel('Frequency [Hz]');
    ylabel('Phase [degrees]');
    title(['Phase - Point 1, ',band_title]);

end


%% 7. Check frequency resolution

for band = 1:2

    f = freq{band,1,1};

    fprintf('\nFrequency band %d:\n',band);
    fprintf('First frequencies: ');
    disp(f(1:10).');

    fprintf('Frequency resolution: %.2f Hz\n',mean(diff(f)));

end


%% 8. Wave decomposition

%% 8. Wave decomposition for both excitations

for band = 1:length(frequency_ranges)

    % Frequency vector
    f = freq{band,1,1};

    % Check that all measurements have matching frequency vectors
    for excitation = 1:2
        for p = 1:4

            if ~isequal(f, freq{band,excitation,p})
                error('Frequency vectors do not match!');
            end

        end
    end

    % Calculate bending wave number
    k = sqrt(2*pi*f).*(rho*h/D).^(1/4);

    % Exponential terms
    pjk = exp(1i*k*s);
    mjk = exp(-1i*k*s);
    jks = 2i*sin(k*s);

    % Calculate waves for both excitation cases
    for excitation = 1:2

        H1 = H{band,excitation,1};
        H2 = H{band,excitation,2};
        H3 = H{band,excitation,3};
        H4 = H{band,excitation,4};

        % Beam A: points 1 and 2 (right side)
        Am{band,excitation} = ...
            mjk.*(H1.*pjk-H2)./jks;

        Ap{band,excitation} = ...
            pjk.*(H2-H1.*mjk)./jks;

        % Beam B: points 3 and 4 (left side)
        Bm{band,excitation} = ...
            mjk.*(H4.*pjk-H3)./jks;

        Bp{band,excitation} = ...
            pjk.*(H3-H4.*mjk)./jks;

    end
end

disp('Wave decomposition completed for both excitations!');

%% 9. Calculate scattering coefficients using equation 10.24

for band = 1:length(frequency_ranges)

    f = freq{band,1,1};
    N = length(f);

    % Preallocate coefficient vectors
    ra{band}  = nan(N,1);
    rb{band}  = nan(N,1);
    tab{band} = nan(N,1);
    tba{band} = nan(N,1);

    % Calculate coefficients at each frequency
    for n = 1:N

        % Matrix X: incoming waves
        X = [Am{band,1}(n), Am{band,2}(n);
             Bm{band,1}(n), Bm{band,2}(n)];

        % Matrix Y: outgoing waves
        Y = [Ap{band,1}(n), Ap{band,2}(n);
             Bp{band,1}(n), Bp{band,2}(n)];

        % Avoid frequencies where X is singular or ill-conditioned
        if rcond(X) > 1e-10

            % Scattering matrix: S = Y/X
            S = Y / X;

            % Extract coefficients
            ra{band}(n)  = S(1,1);
            tba{band}(n) = S(1,2);
            tab{band}(n) = S(2,1);
            rb{band}(n)  = S(2,2);

        end
    end

end

disp('Scattering coefficients calculated!');

%% Check conditioning of the incoming-wave matrix

for band = 1:2

    f = freq{band,1,1};
    N = length(f);

    condition = nan(N,1);

    for n = 1:N

        X = [Am{band,1}(n), Am{band,2}(n);
             Bm{band,1}(n), Bm{band,2}(n)];

        condition(n) = rcond(X);

    end

    if band == 1
        valid = f >= 100 & f <= 2300;
        band_title = '100-2300 Hz';
    else
        valid = f >= 2300 & f <= 5000;
        band_title = '2300-5000 Hz';
    end

    figure;
    semilogx(f(valid),condition(valid));
    grid on;

    xlabel('Frequency [Hz]');
    ylabel('rcond(X)');
    title(['Conditioning of incoming-wave matrix - ',band_title]);

    fprintf('\n%s\n',band_title);
    fprintf('Frequencies with rcond > 1e-10: %.1f %%\n', ...
        100*sum(condition(valid)>1e-10)/sum(valid));

end
%% Check conditioning of incoming-wave matrix


rcond_X{band}(n) = rcond(X);
rcond_X{band} = nan(N,1);
for band = 1:2

    f = freq{band,1,1};
    rcond_values = rcond_X{band};

    if band == 1
        valid = f >= 100 & f <= 2300;
    else
        valid = f >= 2300 & f <= 5000;
    end

    values = rcond_values(valid);

    fprintf('\nBand %d:\n', band);
    fprintf('Median rcond: %.5f\n', median(values));
    fprintf('Minimum rcond: %.5f\n', min(values));

    fprintf('Fraction below 0.01: %.1f %%\n', ...
        100*sum(values < 0.01)/length(values));

    fprintf('Fraction below 0.001: %.1f %%\n', ...
        100*sum(values < 0.001)/length(values));

    fprintf('Fraction below 0.0001: %.1f %%\n', ...
        100*sum(values < 0.0001)/length(values));

end
%% 10. Calculate transmission loss and check reciprocity

for band = 1:length(frequency_ranges)

    % Transmission loss
    TL{band} = -10*log10(abs(tab{band}).^2);

    % Difference between transmission coefficients
    reciprocity_error{band} = abs(tab{band} - tba{band});

end

disp('Transmission loss calculated!');

%% 11. Check reciprocity

for band = 1:2

    f = freq{band,1,1};

    if band == 1
        valid = f >= 100 & f <= 2300;
    else
        valid = f >= 2300 & f <= 5000;
    end

    valid = valid & isfinite(tab{band}) & isfinite(tba{band});

    % Relative difference between transmission coefficients
    relative_error = abs(tab{band}(valid)-tba{band}(valid)) ...
        ./ max(abs(tab{band}(valid)),abs(tba{band}(valid)));

    fprintf('\nBand %d:\n',band);
    fprintf('Mean relative reciprocity error: %.4f\n',mean(relative_error));
    fprintf('Maximum relative reciprocity error: %.4f\n',max(relative_error));

end


%% 12. Plot transmission loss

for band = 1:2

    f = freq{band,1,1};

    if band == 1
        valid = f >= 100 & f <= 2300;
        band_title = '100-2300 Hz';
    else
        valid = f >= 2300 & f <= 5000;
        band_title = '2300-5000 Hz';
    end

    valid = valid & isfinite(TL{band});

    figure;

    semilogx(f(valid),TL{band}(valid),'LineWidth',1);
    grid on;

    xlabel('Frequency [Hz]');
    ylabel('Transmission loss [dB]');
    title(['Transmission loss - ',band_title]);

end