function cumISE = ISE(u)
      
persistent acum cumISE

    e2 = u; 
    cumISE = acum + e2;
    acum = cumISE;
        

    sys = acum;
end

